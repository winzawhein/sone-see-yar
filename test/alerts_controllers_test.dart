import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sone_see_yar/core/config/environment.dart';
import 'package:sone_see_yar/features/chat/application/controllers/chat_controller.dart';
import 'package:sone_see_yar/features/chat/application/controllers/chat_presence.dart';
import 'package:sone_see_yar/features/chat/data/chat_socket.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/push/push_messaging_service.dart';
import 'package:sone_see_yar/core/push/push_payload.dart';
import 'package:sone_see_yar/core/services/app_notice.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/features/auth/application/providers/auth_providers.dart';
import 'package:sone_see_yar/features/notifications/application/controllers/alerts_inbox_controller.dart';
import 'package:sone_see_yar/features/notifications/application/controllers/push_coordinator.dart';
import 'package:sone_see_yar/features/notifications/application/controllers/unread_count_controller.dart';
import 'package:sone_see_yar/features/notifications/application/providers/notifications_providers.dart';
import 'package:sone_see_yar/features/settings/application/controllers/alert_settings_controller.dart';
import 'package:sone_see_yar/features/settings/application/providers/settings_providers.dart';
import 'package:sone_see_yar/features/system/application/controllers/system_controller.dart';
import 'package:sone_see_yar/shared/providers/language.dart';

import 'alerts_test_support.dart';

Future<void> settle() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

class _TestLanguage extends Language {
  @override
  Future<void> setLocale(String locale) async {
    state = locale == 'my' ? 'my' : 'en';
  }
}

ProviderContainer _notificationsContainer({
  required FakeNotificationsRepository notifications,
  MemoryTokenStore? store,
  FakeSettingsRepository? settings,
}) {
  final container = ProviderContainer(
    overrides: [
      tokenStoreProvider.overrideWithValue(store ?? MemoryTokenStore('token')),
      notificationsRepositoryProvider.overrideWithValue(notifications),
      if (settings != null)
        settingsRepositoryProvider.overrideWithValue(settings),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

ProviderContainer _settingsContainer({
  required FakeSettingsRepository settings,
  MemoryTokenStore? store,
  FakeNotificationsRepository? notifications,
}) {
  final container = ProviderContainer(
    overrides: [
      tokenStoreProvider.overrideWithValue(store ?? MemoryTokenStore('token')),
      settingsRepositoryProvider.overrideWithValue(settings),
      notificationsRepositoryProvider.overrideWithValue(
        notifications ?? FakeNotificationsRepository(),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

ProviderContainer _pushContainer({
  required FakePushMessagingService service,
  FakeNotificationsRepository? notifications,
  FakeDeviceRegistrar? registrar,
  FakeUrlLauncherService? launcher,
  FakePushNavigator? navigator,
  String? activeChat,
  bool foreground = true,
  bool billing = true,
  bool chat = true,
  List<String>? chatReads,
  MemoryTokenStore? store,
}) {
  final container = ProviderContainer(
    overrides: [
      tokenStoreProvider.overrideWithValue(store ?? MemoryTokenStore()),
      deviceRegistrarProvider.overrideWithValue(
        registrar ?? FakeDeviceRegistrar(),
      ),
      pushMessagingServiceProvider.overrideWithValue(service),
      urlLauncherServiceProvider.overrideWithValue(
        launcher ?? FakeUrlLauncherService(),
      ),
      notificationsRepositoryProvider.overrideWithValue(
        notifications ?? FakeNotificationsRepository(),
      ),
      billingEnabledProvider.overrideWithValue(billing),
      chatEnabledProvider.overrideWithValue(chat),
      if (chatReads != null) ...[
        inboxProvider.overrideWith((ref) {
          chatReads.add('inbox');
          return const Stream.empty();
        }),
        threadProvider.overrideWith((ref, id) {
          chatReads.add(id);
          return const Stream.empty();
        }),
      ],
      activeChatProvider.overrideWithBuild((_, _) => activeChat),
      chatForegroundProvider.overrideWithBuild((_, _) => foreground),
      pushNavigatorProvider.overrideWithValue(navigator ?? FakePushNavigator()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('UnreadCountController', () {
    test('seeds, refreshes, clamps and resets on session expiry', () async {
      final notifications = FakeNotificationsRepository(unread: 4);
      final container = _notificationsContainer(notifications: notifications);
      await container.read(sessionProvider.notifier).save('token');
      final sub = container.listen(unreadCountProvider, (_, _) {});
      addTearDown(sub.close);
      final controller = container.read(unreadCountProvider.notifier);

      expect(container.read(unreadCountProvider), 0);
      controller.seed(5);
      expect(container.read(unreadCountProvider), 5);
      await controller.refresh();
      expect(container.read(unreadCountProvider), 4);

      notifications.errors['unread'] = [const AppFailure(FailureKind.offline)];
      await controller.refresh();
      expect(container.read(unreadCountProvider), 4);

      controller.decrement(10);
      expect(container.read(unreadCountProvider), 0);
      controller.seed(2);
      controller.decrement();
      expect(container.read(unreadCountProvider), 1);
      controller.restore(7);
      expect(container.read(unreadCountProvider), 7);
      controller.setCount(-3);
      expect(container.read(unreadCountProvider), 0);

      await container
          .read(sessionProvider.notifier)
          .expire(reason: 'session_expired');
      expect(container.read(unreadCountProvider), 0);
    });
  });

  group('AlertsInboxController', () {
    test(
      'loads page 1, refreshes unread, paginates and deduplicates',
      () async {
        final notifications = FakeNotificationsRepository(
          items: [for (var i = 0; i < 25; i++) notificationJson(id: 'N$i')],
          unread: 25,
        );
        final container = _notificationsContainer(notifications: notifications);
        await container.read(sessionProvider.notifier).save('token');
        final sub = container.listen(alertsInboxControllerProvider, (_, _) {});
        addTearDown(sub.close);

        final first = await container.read(
          alertsInboxControllerProvider.future,
        );
        expect(first.items, hasLength(20));
        expect(first.hasMore, isTrue);
        expect(notifications.queries.single, {'page': 1});
        await settle();
        expect(container.read(unreadCountProvider), 25);

        await container.read(alertsInboxControllerProvider.notifier).loadMore();
        await settle();
        final second = container.read(alertsInboxControllerProvider).value!;
        expect(second.items, hasLength(25));
        expect(second.meta!.currentPage, 2);
        expect(second.hasMore, isFalse);
        expect(notifications.queries.last, {'page': 2});

        final dedupeRepo = FakeNotificationsRepository(
          items: [
            notificationJson(id: 'A'),
            notificationJson(id: 'B'),
            notificationJson(id: 'C'),
            notificationJson(id: 'B'),
          ],
          perPage: 2,
        );
        final dedupe = _notificationsContainer(notifications: dedupeRepo);
        await dedupe.read(sessionProvider.notifier).save('token');
        final sub2 = dedupe.listen(alertsInboxControllerProvider, (_, _) {});
        addTearDown(sub2.close);
        await dedupe.read(alertsInboxControllerProvider.future);
        await dedupe.read(alertsInboxControllerProvider.notifier).loadMore();
        expect(
          dedupe
              .read(alertsInboxControllerProvider)
              .value!
              .items
              .map((e) => e.id),
          ['A', 'B', 'C'],
        );
      },
    );

    test('load-more failure keeps items and retry appends', () async {
      final notifications = FakeNotificationsRepository(
        items: [for (var i = 0; i < 25; i++) notificationJson(id: 'N$i')],
      );
      final container = _notificationsContainer(notifications: notifications);
      await container.read(sessionProvider.notifier).save('token');
      final sub = container.listen(alertsInboxControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(alertsInboxControllerProvider.future);

      notifications.errors['mine'] = [const AppFailure(FailureKind.offline)];
      await container.read(alertsInboxControllerProvider.notifier).loadMore();
      var state = container.read(alertsInboxControllerProvider).value!;
      expect(state.items, hasLength(20));
      expect(state.loadMoreError, isA<AppFailure>());
      expect(state.loadingMore, isFalse);

      await container.read(alertsInboxControllerProvider.notifier).loadMore();
      state = container.read(alertsInboxControllerProvider).value!;
      expect(state.items, hasLength(25));
      expect(state.loadMoreError, isNull);
    });

    test(
      'refresh replaces items, keeps cache on error and reloads after error',
      () async {
        final notifications = FakeNotificationsRepository(
          items: [notificationJson(id: 'N1')],
          unread: 1,
        );
        final container = _notificationsContainer(notifications: notifications);
        await container.read(sessionProvider.notifier).save('token');
        final sub = container.listen(alertsInboxControllerProvider, (_, _) {});
        addTearDown(sub.close);
        await container.read(alertsInboxControllerProvider.future);
        await settle();

        notifications.items = [notificationJson(id: 'N2', isRead: true)];
        await container.read(alertsInboxControllerProvider.notifier).refresh();
        await settle();
        var state = container.read(alertsInboxControllerProvider).value!;
        expect(state.items.single.id, 'N2');
        expect(state.refreshError, isNull);

        notifications.errors['mine'] = [const AppFailure(FailureKind.offline)];
        await container.read(alertsInboxControllerProvider.notifier).refresh();
        state = container.read(alertsInboxControllerProvider).value!;
        expect(state.items.single.id, 'N2');
        expect(state.refreshError, isA<AppFailure>());

        notifications.errors['mine'] = [const AppFailure(FailureKind.offline)];
        container.invalidate(alertsInboxControllerProvider);
        await expectLater(
          container.read(alertsInboxControllerProvider.future),
          throwsA(isA<AppFailure>()),
        );
        expect(
          container.read(alertsInboxControllerProvider),
          isA<AsyncError>(),
        );
        container.invalidate(alertsInboxControllerProvider);
        final retried = await container.read(
          alertsInboxControllerProvider.future,
        );
        expect(retried.items.single.id, 'N2');
      },
    );

    test(
      'mark read optimistically updates state and skips already read',
      () async {
        final notifications = FakeNotificationsRepository(
          items: [
            notificationJson(id: 'N1'),
            notificationJson(id: 'N2'),
          ],
          unread: 2,
        );
        final container = _notificationsContainer(notifications: notifications);
        await container.read(sessionProvider.notifier).save('token');
        final sub = container.listen(alertsInboxControllerProvider, (_, _) {});
        final unreadSub = container.listen(unreadCountProvider, (_, _) {});
        addTearDown(sub.close);
        addTearDown(unreadSub.close);
        await container.read(alertsInboxControllerProvider.future);
        await settle();
        expect(container.read(unreadCountProvider), 2);

        final gate = Completer<void>();
        notifications.markReadGate = gate;
        final notifier = container.read(alertsInboxControllerProvider.notifier);
        final future = notifier.markReadOptimistic('N1');
        await Future<void>.delayed(Duration.zero);
        var state = container.read(alertsInboxControllerProvider).value!;
        expect(state.items.first.isRead, isTrue);
        expect(state.pendingReadIds, contains('N1'));
        expect(container.read(unreadCountProvider), 1);

        gate.complete();
        expect(await future, MarkReadOutcome.ok);
        state = container.read(alertsInboxControllerProvider).value!;
        expect(state.pendingReadIds, isEmpty);
        expect(state.items.first.isRead, isTrue);
        expect(
          await notifier.markReadOptimistic('N1'),
          MarkReadOutcome.skipped,
        );
        expect(
          notifications.calls.where((call) => call == 'markRead:N1'),
          hasLength(1),
        );
        expect(
          await notifier.markReadOptimistic('missing'),
          MarkReadOutcome.skipped,
        );
      },
    );

    test('mark read 404 removes item and shows notice', () async {
      final notifications = FakeNotificationsRepository(
        items: [
          notificationJson(id: 'N1'),
          notificationJson(id: 'N2'),
        ],
        unread: 2,
      );
      notifications.errors['markRead:N1'] = [
        const AppFailure(FailureKind.notFound, status: 404, code: 'NOT_FOUND'),
      ];
      final container = _notificationsContainer(notifications: notifications);
      await container.read(sessionProvider.notifier).save('token');
      final sub = container.listen(alertsInboxControllerProvider, (_, _) {});
      final unreadSub = container.listen(unreadCountProvider, (_, _) {});
      addTearDown(sub.close);
      addTearDown(unreadSub.close);
      await container.read(alertsInboxControllerProvider.future);
      await settle();

      final outcome = await container
          .read(alertsInboxControllerProvider.notifier)
          .markReadOptimistic('N1');
      expect(outcome, MarkReadOutcome.removed);
      final state = container.read(alertsInboxControllerProvider).value!;
      expect(state.items.map((e) => e.id), ['N2']);
      await settle();
      expect(notifications.calls.where((c) => c == 'unread').length, 2);
      final notice = container.read(inAppNoticeProvider);
      expect(notice?.title, 'This notification is no longer available.');
    });

    test(
      'mark read network failure rolls back item and unread count',
      () async {
        final notifications = FakeNotificationsRepository(
          items: [notificationJson(id: 'N1')],
          unread: 1,
        );
        notifications.errors['markRead'] = [
          const AppFailure(FailureKind.offline),
        ];
        final container = _notificationsContainer(notifications: notifications);
        await container.read(sessionProvider.notifier).save('token');
        final sub = container.listen(alertsInboxControllerProvider, (_, _) {});
        final unreadSub = container.listen(unreadCountProvider, (_, _) {});
        addTearDown(sub.close);
        addTearDown(unreadSub.close);
        await container.read(alertsInboxControllerProvider.future);
        await settle();

        final outcome = await container
            .read(alertsInboxControllerProvider.notifier)
            .markReadOptimistic('N1');
        expect(outcome, MarkReadOutcome.failed);
        final state = container.read(alertsInboxControllerProvider).value!;
        expect(state.items.single.isRead, isFalse);
        expect(state.pendingReadIds, isEmpty);
        expect(container.read(unreadCountProvider), 1);
        final notice = container.read(inAppNoticeProvider);
        expect(notice?.title, 'Could not mark as read. Check your connection.');
        expect(notice?.kind, InAppNoticeKind.error);
      },
    );

    test('mark all read optimistic success and failure rollback', () async {
      final notifications = FakeNotificationsRepository(
        items: [
          notificationJson(id: 'N1'),
          notificationJson(id: 'N2'),
        ],
        unread: 2,
      );
      final container = _notificationsContainer(notifications: notifications);
      await container.read(sessionProvider.notifier).save('token');
      final sub = container.listen(alertsInboxControllerProvider, (_, _) {});
      final unreadSub = container.listen(unreadCountProvider, (_, _) {});
      addTearDown(sub.close);
      addTearDown(unreadSub.close);
      await container.read(alertsInboxControllerProvider.future);
      await settle();

      final gate = Completer<void>();
      notifications.readAllGate = gate;
      final notifier = container.read(alertsInboxControllerProvider.notifier);
      final future = notifier.markAllRead();
      await Future<void>.delayed(Duration.zero);
      var state = container.read(alertsInboxControllerProvider).value!;
      expect(state.markingAll, isTrue);
      expect(state.items.every((item) => item.isRead), isTrue);
      expect(container.read(unreadCountProvider), 0);
      expect(await notifier.markAllRead(), isFalse);

      gate.complete();
      expect(await future, isTrue);
      await settle();
      state = container.read(alertsInboxControllerProvider).value!;
      expect(state.markingAll, isFalse);
      expect(container.read(unreadCountProvider), 0);
      expect(notifications.calls.where((c) => c == 'readAll'), hasLength(1));
      expect(
        container.read(inAppNoticeProvider)?.title,
        'All notifications marked as read.',
      );

      final failing = _notificationsContainer(
        notifications: FakeNotificationsRepository(
          items: [
            notificationJson(id: 'N1'),
            notificationJson(id: 'N2'),
          ],
          unread: 2,
        ),
      );
      await failing.read(sessionProvider.notifier).save('token');
      final sub2 = failing.listen(alertsInboxControllerProvider, (_, _) {});
      final unreadSub2 = failing.listen(unreadCountProvider, (_, _) {});
      addTearDown(sub2.close);
      addTearDown(unreadSub2.close);
      await failing.read(alertsInboxControllerProvider.future);
      await settle();
      final failingRepo = failing.read(
        notificationsRepositoryProvider,
      ) as FakeNotificationsRepository;
      failingRepo.errors['readAll'] = [
        const AppFailure(FailureKind.server, status: 500),
      ];
      final ok = await failing
          .read(alertsInboxControllerProvider.notifier)
          .markAllRead();
      expect(ok, isFalse);
      await settle();
      final rolledBack = failing.read(alertsInboxControllerProvider).value!;
      expect(rolledBack.markingAll, isFalse);
      expect(rolledBack.items.every((item) => !item.isRead), isTrue);
      expect(rolledBack.actionError, 'Could not mark all as read. Try again.');
      expect(failing.read(unreadCountProvider), 2);
    });

    test('language change rebuilds inbox and refetches', () async {
      final notifications = FakeNotificationsRepository(
        items: [notificationJson(id: 'N1')],
      );
      final container = ProviderContainer(
        overrides: [
          tokenStoreProvider.overrideWithValue(MemoryTokenStore('token')),
          notificationsRepositoryProvider.overrideWithValue(notifications),
          languageProvider.overrideWith(_TestLanguage.new),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sessionProvider.notifier).save('token');
      final sub = container.listen(alertsInboxControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(alertsInboxControllerProvider.future);
      expect(notifications.calls.where((c) => c == 'mine:1'), hasLength(1));
      await container.read(languageProvider.notifier).setLocale('my');
      await container.read(alertsInboxControllerProvider.future);
      await settle();
      expect(
        notifications.calls.where((c) => c == 'mine:1').length,
        greaterThanOrEqualTo(2),
      );
    });
  });

  group('AlertSettingsController', () {
    test(
      'loads, saves marketing optimistically, blocks races and rolls back',
      () async {
        final settings = FakeSettingsRepository(marketing: true);
        final container = _settingsContainer(settings: settings);
        await container.read(sessionProvider.notifier).save('token');
        final sub = container.listen(
          alertSettingsControllerProvider,
          (_, _) {},
        );
        addTearDown(sub.close);

        final initial = await container.read(
          alertSettingsControllerProvider.future,
        );
        expect(initial.marketing, isTrue);
        expect(initial.saving, isFalse);

        final gate = Completer<void>();
        settings.updateGate = gate;
        final notifier = container.read(
          alertSettingsControllerProvider.notifier,
        );
        final future = notifier.setMarketing(false);
        await Future<void>.delayed(Duration.zero);
        var state = container.read(alertSettingsControllerProvider).value!;
        expect(state.marketing, isFalse);
        expect(state.saving, isTrue);
        expect(await notifier.setMarketing(true), isFalse);

        gate.complete();
        expect(await future, isTrue);
        state = container.read(alertSettingsControllerProvider).value!;
        expect(state.marketing, isFalse);
        expect(state.saving, isFalse);
        expect(state.message, 'Notification settings saved.');
        expect(settings.updateBodies, [
          {'marketing': false},
        ]);
        expect(settings.calls.where((c) => c == 'update'), hasLength(1));

        settings.errors['update'] = [const AppFailure(FailureKind.offline)];
        expect(await notifier.setMarketing(true), isFalse);
        state = container.read(alertSettingsControllerProvider).value!;
        expect(state.marketing, isFalse);
        expect(state.saving, isFalse);
        expect(state.error, 'Could not save settings. Try again.');
        expect(state.message, isNull);

        settings.errors['update'] = [
          const AppFailure(
            FailureKind.validation,
            status: 422,
            code: 'VALIDATION_ERROR',
            details: {
              'marketing': ['The marketing field must be true or false.'],
            },
          ),
        ];
        expect(await notifier.setMarketing(true), isFalse);
        state = container.read(alertSettingsControllerProvider).value!;
        expect(state.marketing, isFalse);
        expect(state.error, 'The marketing field must be true or false.');
      },
    );

    test('language change rebuilds alert settings', () async {
      final settings = FakeSettingsRepository(marketing: true);
      final container = ProviderContainer(
        overrides: [
          tokenStoreProvider.overrideWithValue(MemoryTokenStore('token')),
          settingsRepositoryProvider.overrideWithValue(settings),
          notificationsRepositoryProvider.overrideWithValue(
            FakeNotificationsRepository(),
          ),
          languageProvider.overrideWith(_TestLanguage.new),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sessionProvider.notifier).save('token');
      final sub = container.listen(alertSettingsControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(alertSettingsControllerProvider.future);
      expect(settings.calls.where((c) => c == 'preferences'), hasLength(1));
      await container.read(languageProvider.notifier).setLocale('my');
      await container.read(alertSettingsControllerProvider.future);
      await settle();
      expect(
        settings.calls.where((c) => c == 'preferences').length,
        greaterThanOrEqualTo(2),
      );
    });
  });

  group('PushCoordinator', () {
    test(
      'registers token after auth with lowercase platform and version',
      () async {
        final service = FakePushMessagingService(
          status: PushPermissionStatus.authorized,
          token: 'fcm-1',
        );
        final registrar = FakeDeviceRegistrar();
        final container = _pushContainer(
          service: service,
          registrar: registrar,
        );
        final sub = container.listen(pushCoordinatorProvider, (_, _) {});
        addTearDown(sub.close);
        final coordinator = container.read(pushCoordinatorProvider.notifier);
        await coordinator.initialize();
        await container.read(sessionProvider.notifier).save('token');
        await settle();

        expect(registrar.registrations, hasLength(1));
        final registration = registrar.registrations.single;
        expect(registration.fcmToken, 'fcm-1');
        expect(registration.platform, Environment.apiPlatform);
        expect(registration.platform, registration.platform.toLowerCase());
        expect(registration.appVersion, Environment.version);
        expect(
          container.read(pushCoordinatorProvider).permissionStatus,
          PushPermissionStatus.authorized,
        );
        await service.close();
      },
    );

    test(
      'prompts permission once after first auth and retries from settings',
      () async {
        final service = FakePushMessagingService(
          status: PushPermissionStatus.notDetermined,
          requestResult: PushPermissionStatus.authorized,
          token: 'fcm-2',
        );
        final registrar = FakeDeviceRegistrar();
        final container = _pushContainer(
          service: service,
          registrar: registrar,
        );
        final sub = container.listen(pushCoordinatorProvider, (_, _) {});
        addTearDown(sub.close);
        final coordinator = container.read(pushCoordinatorProvider.notifier);
        await coordinator.initialize();
        expect(
          container.read(pushCoordinatorProvider).permissionStatus,
          PushPermissionStatus.notDetermined,
        );

        await container.read(sessionProvider.notifier).save('token');
        await settle();
        expect(service.requestPermissionCalls, 1);
        expect(registrar.registrations, hasLength(1));
        expect(
          container.read(pushCoordinatorProvider).permissionStatus,
          PushPermissionStatus.authorized,
        );

        await container
            .read(sessionProvider.notifier)
            .expire(reason: 'logged_out');
        await container.read(sessionProvider.notifier).save('token');
        await settle();
        expect(service.requestPermissionCalls, 1);
        await service.close();

        final deniedService = FakePushMessagingService(
          status: PushPermissionStatus.denied,
          token: 'fcm-3',
        );
        final deniedRegistrar = FakeDeviceRegistrar();
        final denied = _pushContainer(
          service: deniedService,
          registrar: deniedRegistrar,
        );
        final deniedSub = denied.listen(pushCoordinatorProvider, (_, _) {});
        addTearDown(deniedSub.close);
        final deniedCoordinator = denied.read(pushCoordinatorProvider.notifier);
        await deniedCoordinator.initialize();
        await denied.read(sessionProvider.notifier).save('token');
        await settle();
        expect(deniedService.requestPermissionCalls, 0);
        expect(deniedRegistrar.registrations, isEmpty);
        expect(
          denied.read(pushCoordinatorProvider).permissionStatus,
          PushPermissionStatus.denied,
        );

        deniedService.requestResult = PushPermissionStatus.authorized;
        expect(
          await deniedCoordinator.requestPermission(),
          PushPermissionStatus.authorized,
        );
        await settle();
        expect(deniedRegistrar.registrations, hasLength(1));
        await deniedService.close();
      },
    );

    test('token refresh re-registers and dedupes', () async {
      final service = FakePushMessagingService(
        status: PushPermissionStatus.authorized,
        token: 'fcm-a',
      );
      final registrar = FakeDeviceRegistrar();
      final container = _pushContainer(service: service, registrar: registrar);
      final sub = container.listen(pushCoordinatorProvider, (_, _) {});
      addTearDown(sub.close);
      final coordinator = container.read(pushCoordinatorProvider.notifier);
      await coordinator.initialize();
      await container.read(sessionProvider.notifier).save('token');
      await settle();
      expect(registrar.registrations, hasLength(1));

      service.emitTokenRefresh('fcm-b');
      await settle();
      service.emitTokenRefresh('fcm-b');
      await settle();
      expect(registrar.registrations.map((e) => e.fcmToken), [
        'fcm-a',
        'fcm-b',
      ]);
      await service.close();
    });

    test('noop push service registers nothing', () async {
      final registrar = FakeDeviceRegistrar();
      final container = ProviderContainer(
        overrides: [
          tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
          deviceRegistrarProvider.overrideWithValue(registrar),
          notificationsRepositoryProvider.overrideWithValue(
            FakeNotificationsRepository(),
          ),
        ],
      );
      addTearDown(container.dispose);
      final coordinator = container.read(pushCoordinatorProvider.notifier);
      await coordinator.initialize();
      await container.read(sessionProvider.notifier).save('token');
      await settle();
      expect(registrar.registrations, isEmpty);
    });

    test('socket chat shows once, skips own messages and opens the conversation', () async {
      final service = FakePushMessagingService(status: PushPermissionStatus.authorized, token: 'fcm');
      addTearDown(service.close);
      final nav = FakePushNavigator();
      final container = _pushContainer(service: service, navigator: nav);
      final coordinator = container.read(pushCoordinatorProvider.notifier);
      await coordinator.initialize();
      await container.read(sessionProvider.notifier).save('token');
      await settle();
      ChatEvent event(bool mine) => (event: 'message.created', data: {
        'conversation_id': 'C2',
        'message': {'id': 'M1', 'body': 'Hello', 'is_mine': mine}
      });
      coordinator.handleChatEvent(event(true));
      expect(container.read(inAppNoticeProvider), isNull);
      coordinator.handleChatEvent(event(false));
      final notice = container.read(inAppNoticeProvider)!;
      expect(notice.body, 'Hello');
      container.read(inAppNoticeProvider.notifier).dismiss();
      service.emitForeground(const PushPayload(type: 'chat.message', conversationId: 'C2', messageId: 'M1'));
      await settle();
      expect(container.read(inAppNoticeProvider), isNull);
      await coordinator.handleForegroundPayload(notice.payload!);
      expect(nav.events, contains('push:/messages/C2'));
    });

    for (final active in [true, false]) {
      test('chat keeps banner hidden when ${active ? "viewing same thread" : "in background"}', () async {
        final service = FakePushMessagingService(status: PushPermissionStatus.authorized, token: 'fcm');
        addTearDown(service.close);
        final container = _pushContainer(service: service, activeChat: active ? 'C1' : null, foreground: active);
        final coordinator = container.read(pushCoordinatorProvider.notifier);
        await coordinator.initialize();
        await container.read(sessionProvider.notifier).save('token');
        await settle();
        coordinator.handleChatEvent((event: 'message.created', data: {'conversation_id': 'C1', 'message': {'id': 'M2', 'is_mine': false}}));
        service.emitForeground(const PushPayload(type: 'chat.message', conversationId: 'C1'));
        await settle();
        expect(container.read(inAppNoticeProvider), isNull);
        if (active) {
          service.emitForeground(const PushPayload(type: 'chat.message', conversationId: 'C2'));
          await settle();
          expect(container.read(inAppNoticeProvider)?.payload?.conversationKey, 'C2');
        }
      });
    }

    test('foreground chat refreshes the inbox and only the matching thread', () async {
      final service = FakePushMessagingService(
        status: PushPermissionStatus.authorized, token: 'fcm',
      );
      addTearDown(service.close);
      final reads = <String>[];
      final container = _pushContainer(service: service, chatReads: reads);
      container.listen(pushCoordinatorProvider, (_, _) {});
      await container.read(pushCoordinatorProvider.notifier).initialize();
      await container.read(sessionProvider.notifier).save('token');
      container.listen(inboxProvider, (_, _) {});
      container.listen(threadProvider('C1'), (_, _) {});
      container.listen(threadProvider('C2'), (_, _) {});
      await settle();
      reads.clear();
      service.emitForeground(const PushPayload(type: 'chat.message', conversationId: 'C1'));
      await settle();
      expect(reads, unorderedEquals(['inbox', 'C1']));
    });

    test('foreground inbox push refreshes unread and shows banner', () async {
      final service = FakePushMessagingService(
        status: PushPermissionStatus.authorized,
        token: 'fcm',
      );
      final notifications = FakeNotificationsRepository(unread: 3);
      final container = _pushContainer(
        service: service,
        notifications: notifications,
      );
      final sub = container.listen(pushCoordinatorProvider, (_, _) {});
      addTearDown(sub.close);
      final coordinator = container.read(pushCoordinatorProvider.notifier);
      await coordinator.initialize();
      await container.read(sessionProvider.notifier).save('token');
      await settle();
      final unreadSub = container.listen(unreadCountProvider, (_, _) {});
      addTearDown(unreadSub.close);
      final inboxSub = container.listen(
        alertsInboxControllerProvider,
        (_, _) {},
      );
      addTearDown(inboxSub.close);
      await settle();
      final mineBefore = notifications.calls.where((c) => c == 'mine:1').length;

      final payload = const PushPayload(
        type: 'listing.removed',
        id: 'L1',
        notificationId: 'N1',
        title: 'Listing removed',
        body: 'Reason',
      );
      service.emitForeground(payload);
      await settle();
      final notice = container.read(inAppNoticeProvider);
      expect(notice?.isPush, isTrue);
      expect(notice?.title, 'Listing removed');
      expect(notice?.body, 'Reason');
      expect(container.read(unreadCountProvider), 3);
      expect(notifications.calls, contains('unread'));
      expect(
        notifications.calls.where((c) => c == 'mine:1').length,
        greaterThan(mineBefore),
      );

      service.emitForeground(
        const PushPayload(
          type: 'chat.message',
          id: 'C1',
          conversationId: 'C1',
          title: 'Alice',
          body: 'Hi',
        ),
      );
      await settle();
      expect(container.read(inAppNoticeProvider)?.title, 'Alice');
      container.read(inAppNoticeProvider.notifier).dismiss();
      expect(container.read(inAppNoticeProvider), isNull);
      await service.close();
    });

    test(
      'foreground suspended push clears session and routes login suspended',
      () async {
        final service = FakePushMessagingService(
          status: PushPermissionStatus.authorized,
          token: 'fcm',
        );
        final navigator = FakePushNavigator();
        final store = MemoryTokenStore();
        final container = _pushContainer(
          service: service,
          navigator: navigator,
          store: store,
        );
        final sub = container.listen(pushCoordinatorProvider, (_, _) {});
        addTearDown(sub.close);
        final coordinator = container.read(pushCoordinatorProvider.notifier);
        await coordinator.initialize();
        await container.read(sessionProvider.notifier).save('token');
        await settle();
        expect(container.read(sessionProvider).isAuthenticated, isTrue);

        service.emitForeground(
          const PushPayload(
            type: 'account.suspended',
            notificationId: 'N9',
            body: 'Your account was suspended.',
          ),
        );
        await settle();
        expect(container.read(sessionProvider).isGuest, isTrue);
        expect(store.value, isNull);
        expect(navigator.events, contains('go:/login?reason=suspended'));
        expect(
          container.read(authNoticeProvider)?.message,
          'Your account was suspended.',
        );
        expect(container.read(inAppNoticeProvider), isNull);
        await service.close();
      },
    );

    test(
      'opened push marks notification read, routes per type and dedupes',
      () async {
        final service = FakePushMessagingService(
          status: PushPermissionStatus.authorized,
          token: 'fcm',
        );
        final notifications = FakeNotificationsRepository(
          items: [notificationJson(id: 'N1')],
          unread: 3,
        );
        final navigator = FakePushNavigator();
        final container = _pushContainer(
          service: service,
          notifications: notifications,
          navigator: navigator,
        );
        final sub = container.listen(pushCoordinatorProvider, (_, _) {});
        final unreadSub = container.listen(unreadCountProvider, (_, _) {});
        addTearDown(sub.close);
        addTearDown(unreadSub.close);
        final coordinator = container.read(pushCoordinatorProvider.notifier);
        await coordinator.initialize();
        await container.read(sessionProvider.notifier).save('token');
        await settle();
        container.read(unreadCountProvider.notifier).seed(3);

        const payload = PushPayload(
          type: 'listing.removed',
          id: 'L1',
          notificationId: 'N1',
        );
        service.emitOpened(payload);
        await settle();
        service.emitOpened(payload);
        await settle();
        expect(
          notifications.calls.where((c) => c == 'markRead:N1'),
          hasLength(1),
        );
        expect(container.read(unreadCountProvider), 2);
        expect(
          navigator.events.where((e) => e == 'go:/profile?tab=rejected'),
          hasLength(1),
        );

        service.emitOpened(const PushPayload(type: 'order.paid', id: 'O1'));
        await settle();
        expect(navigator.events, contains('go:/profile/orders/O1'));

        service.emitOpened(
          const PushPayload(type: 'featured.started', id: 'L2'),
        );
        await settle();
        expect(navigator.events, contains('go:/listings/L2'));

        service.emitOpened(
          const PushPayload(
            type: 'chat.message',
            id: 'C1',
            conversationId: 'C1',
          ),
        );
        await settle();
        expect(navigator.events, contains('go:/messages/C1'));

        service.emitOpened(
          const PushPayload(type: 'announcement', url: '/pages/terms'),
        );
        await settle();
        expect(navigator.events, contains('go:/pages/terms'));

        service.emitOpened(const PushPayload(type: 'unknown.future', id: 'X'));
        await settle();
        expect(navigator.events.where((e) => e.contains('X')), isEmpty);
        await service.close();
      },
    );

    test(
      'billing and chat disabled fallbacks show notices instead of routes',
      () async {
        final service = FakePushMessagingService(
          status: PushPermissionStatus.authorized,
          token: 'fcm',
        );
        final navigator = FakePushNavigator();
        final container = _pushContainer(
          service: service,
          navigator: navigator,
          billing: false,
          chat: false,
        );
        final sub = container.listen(pushCoordinatorProvider, (_, _) {});
        addTearDown(sub.close);
        final coordinator = container.read(pushCoordinatorProvider.notifier);
        await coordinator.initialize();
        await container.read(sessionProvider.notifier).save('token');
        await settle();

        service.emitOpened(const PushPayload(type: 'order.paid', id: 'O1'));
        await settle();
        expect(navigator.events, isEmpty);
        expect(
          container.read(inAppNoticeProvider)?.title,
          'Orders are not available right now.',
        );

        service.emitOpened(
          const PushPayload(
            type: 'chat.message',
            id: 'C1',
            conversationId: 'C1',
          ),
        );
        await settle();
        expect(navigator.events, isEmpty);
        expect(
          container.read(inAppNoticeProvider)?.title,
          'Chat is temporarily unavailable.',
        );
        await service.close();
      },
    );

    test('announcement external uses launcher', () async {
      final service = FakePushMessagingService(
        status: PushPermissionStatus.authorized,
        token: 'fcm',
      );
      final launcher = FakeUrlLauncherService(result: true);
      final navigator = FakePushNavigator();
      final container = _pushContainer(
        service: service,
        launcher: launcher,
        navigator: navigator,
      );
      final sub = container.listen(pushCoordinatorProvider, (_, _) {});
      addTearDown(sub.close);
      final coordinator = container.read(pushCoordinatorProvider.notifier);
      await coordinator.initialize();
      await container.read(sessionProvider.notifier).save('token');
      await settle();
      service.emitOpened(
        const PushPayload(
          type: 'announcement',
          url: 'https://www.soneseeyar.com/promo',
        ),
      );
      await settle();
      expect(launcher.opened, ['https://www.soneseeyar.com/promo']);
      expect(navigator.events, isEmpty);
      await service.close();
    });

    test('cold start waits for session restore and handles once', () async {
      final initial = const PushPayload(
        type: 'listing.removed',
        id: 'L1',
        notificationId: 'N1',
      );
      final service = FakePushMessagingService(
        status: PushPermissionStatus.authorized,
        token: 'fcm',
        initialMessage: initial,
      );
      final navigator = FakePushNavigator();
      final notifications = FakeNotificationsRepository(
        items: [notificationJson(id: 'N1')],
        unread: 1,
      );
      final container = _pushContainer(
        service: service,
        navigator: navigator,
        notifications: notifications,
        store: MemoryTokenStore('token'),
      );
      final sub = container.listen(pushCoordinatorProvider, (_, _) {});
      addTearDown(sub.close);
      expect(container.read(sessionProvider).status, SessionStatus.restoring);
      final coordinator = container.read(pushCoordinatorProvider.notifier);
      await coordinator.initialize();
      await settle();
      expect(navigator.events, isEmpty);
      expect(service.initialMessageCalls, 1);

      await container.read(sessionProvider.notifier).save('token');
      await settle();
      expect(navigator.events, ['go:/profile?tab=rejected']);
      expect(
        notifications.calls.where((c) => c == 'markRead:N1'),
        hasLength(1),
      );

      service.emitOpened(initial);
      await settle();
      expect(
        notifications.calls.where((c) => c == 'markRead:N1'),
        hasLength(1),
      );
      expect(navigator.events, ['go:/profile?tab=rejected']);
      await service.close();
    });

    test('resume refreshes unread and dispose cancels streams', () async {
      final service = FakePushMessagingService(
        status: PushPermissionStatus.authorized,
        token: 'fcm',
      );
      final notifications = FakeNotificationsRepository(unread: 2);
      final container = _pushContainer(
        service: service,
        notifications: notifications,
      );
      final sub = container.listen(pushCoordinatorProvider, (_, _) {});
      final coordinator = container.read(pushCoordinatorProvider.notifier);
      await coordinator.initialize();
      await container.read(sessionProvider.notifier).save('token');
      await settle();
      final unreadSub = container.listen(unreadCountProvider, (_, _) {});
      addTearDown(unreadSub.close);
      final unreadCallsBefore = notifications.calls
          .where((c) => c == 'unread')
          .length;
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      );
      await settle();
      expect(
        notifications.calls.where((c) => c == 'unread').length,
        greaterThan(unreadCallsBefore),
      );
      expect(service.hasStreamListeners, isTrue);
      sub.close();
      container.dispose();
      expect(service.hasStreamListeners, isFalse);
      await service.close();
    });
  });

  group('InAppNoticeController', () {
    test('shows push and messages, dismisses and clears', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final sub = container.listen(inAppNoticeProvider, (_, _) {});
      addTearDown(sub.close);
      final controller = container.read(inAppNoticeProvider.notifier);
      controller.showPush(
        const PushPayload(
          type: 'listing.removed',
          title: 'Removed',
          body: 'Body',
        ),
      );
      expect(container.read(inAppNoticeProvider)?.title, 'Removed');
      expect(container.read(inAppNoticeProvider)?.isPush, isTrue);
      controller.dismiss();
      expect(container.read(inAppNoticeProvider), isNull);

      controller.showMessage(
        'Orders are not available right now.',
        kind: InAppNoticeKind.warning,
      );
      expect(
        container.read(inAppNoticeProvider)?.kind,
        InAppNoticeKind.warning,
      );
      controller.dismiss();
      expect(container.read(inAppNoticeProvider), isNull);
    });
  });
}
