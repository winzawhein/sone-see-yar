import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sone_see_yar/app/app.dart';
import 'package:sone_see_yar/app/router/app_router.dart';
import 'package:sone_see_yar/app/theme/app_colors.dart';
import 'package:sone_see_yar/core/config/environment.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/network/api_client.dart';
import 'package:sone_see_yar/core/push/push_messaging_service.dart';
import 'package:sone_see_yar/core/push/push_payload.dart';
import 'package:sone_see_yar/core/services/app_notice.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/features/notifications/application/controllers/alerts_inbox_controller.dart';
import 'package:sone_see_yar/features/notifications/application/controllers/unread_count_controller.dart';
import 'package:sone_see_yar/features/notifications/application/providers/notifications_providers.dart';
import 'package:sone_see_yar/features/notifications/presentation/pages/notifications_page.dart';
import 'package:sone_see_yar/features/notifications/presentation/widgets/alert_row.dart';
import 'package:sone_see_yar/features/settings/application/providers/settings_providers.dart';
import 'package:sone_see_yar/features/settings/presentation/pages/settings_page.dart';
import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/shared/providers/language.dart';
import 'package:sone_see_yar/shared/providers/theme.dart';
import 'package:sone_see_yar/shared/widgets/action_bar.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_panel.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_toggle.dart';

import 'alerts_test_support.dart';
import 'profile_controllers_test.dart' show Harness, makeHarness;

typedef _Ctx = ({
  Harness h,
  FakeNotificationsRepository notifications,
  FakeSettingsRepository settings,
  FakePushMessagingService push,
  FakeUrlLauncherService launcher,
});

Dio _fakeDio() {
  final dio = Dio(BaseOptions(baseUrl: Environment.baseUrl));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: const {'success': true, 'data': []},
          ),
        );
      },
    ),
  );
  return dio;
}

Future<_Ctx> _ctx({
  List<Fields>? items,
  FakeNotificationsRepository? notifications,
  FakeSettingsRepository? settings,
  FakePushMessagingService? push,
  FakeUrlLauncherService? launcher,
  bool billing = true,
  bool chat = true,
  bool online = true,
  String initial = '/alerts',
  int? seedUnread,
}) async {
  final dio = _fakeDio();
  addTearDown(dio.close);
  final repo =
      notifications ??
      FakeNotificationsRepository(
        items: items ?? [notificationJson()],
        unread: seedUnread ?? 0,
      );
  final settingsRepo = settings ?? FakeSettingsRepository();
  final pushService = push ?? FakePushMessagingService();
  final launcherService = launcher ?? FakeUrlLauncherService();
  final h = await makeHarness(
    billing: billing,
    chat: chat,
    extraOverrides: [
      initialLocationProvider.overrideWithValue(initial),
      onlineProvider.overrideWith((ref) => Stream.value(online)),
      apiClientProvider.overrideWithValue(dio),
      notificationsRepositoryProvider.overrideWithValue(repo),
      settingsRepositoryProvider.overrideWithValue(settingsRepo),
      pushMessagingServiceProvider.overrideWithValue(pushService),
      urlLauncherServiceProvider.overrideWithValue(launcherService),
    ],
  );
  if (seedUnread != null) {
    h.container.read(unreadCountProvider.notifier).seed(seedUnread);
  }
  addTearDown(pushService.close);
  return (
    h: h,
    notifications: repo,
    settings: settingsRepo,
    push: pushService,
    launcher: launcherService,
  );
}

Future<void> _pump(
  WidgetTester tester,
  _Ctx ctx, {
  Size size = const Size(390, 844),
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: ctx.h.container,
      child: const SoneSeeYarApp(),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _finish(WidgetTester tester, _Ctx ctx) async {
  ctx.h.container.read(inAppNoticeProvider.notifier).dismiss();
  await tester.pumpWidget(const SizedBox.shrink());
  // Release retained providers before the widget binding checks pending timers.
  ctx.h.container.dispose();
  await tester.pump(const Duration(milliseconds: 50));
}

Uri _uri(_Ctx ctx) => ctx.h.container.read(routerProvider).state.uri;

void main() {
  testWidgets(
    'inbox renders liquid glass rows, unread state, timestamps and badge',
    (tester) async {
      final ctx = await _ctx(
        items: [
          notificationJson(
            id: 'N1',
            type: 'listing.removed',
            title: 'Listing removed',
            body:
                '"Toyota Belta 2008" was removed by our team: Prohibited item',
            createdAt: '2026-11-19T05:00:00+00:00',
          ),
          notificationJson(
            id: 'N2',
            type: 'order.paid',
            title: 'Payment approved',
            body: 'Your payment has been approved.',
            targetId: 'O1',
            isRead: true,
            readAt: '2026-11-19T05:10:00+00:00',
            createdAt: '2026-11-18T05:00:00+00:00',
          ),
        ],
        seedUnread: 5,
      );
      ctx.notifications.unread = 5;
      await _pump(tester, ctx);

      expect(find.byType(NotificationsPage), findsOneWidget);
      expect(find.byType(ActionBar), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);
      expect(find.byType(GlassPanel), findsWidgets);
      expect(find.byType(AlertRow), findsNWidgets(2));
      expect(find.text('Alerts'), findsNWidgets(2));
      expect(find.bySemanticsLabel('Alert settings'), findsOneWidget);
      expect(find.text('Mark all as read'), findsOneWidget);
      expect(find.text('Listing removed'), findsOneWidget);
      expect(find.text('19 Nov 2026, 11:30'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Listing removed')).style?.fontWeight,
        FontWeight.w600,
      );
      expect(
        tester.widget<Text>(find.text('Payment approved')).style?.fontWeight,
        FontWeight.w500,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'Unread\. Listing removed')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Alerts, 5 unread'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(ActionBar), matching: find.text('5')),
        findsOneWidget,
      );
      await _finish(tester, ctx);
    },
  );

  testWidgets('inbox empty state hides mark all and badge', (tester) async {
    final ctx = await _ctx(items: const [], seedUnread: 0);
    await _pump(tester, ctx);
    expect(find.text('No notifications yet.'), findsOneWidget);
    expect(
      find.text(
        'Alerts about your listings, orders and announcements will appear here.',
      ),
      findsOneWidget,
    );
    expect(find.text('Mark all as read'), findsNothing);
    expect(find.bySemanticsLabel('Alert settings'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'Alerts, \d+ unread')), findsNothing);
    await _finish(tester, ctx);
  });

  testWidgets('pull-to-refresh reloads page 1 and unread count', (
    tester,
  ) async {
    final repo = FakeNotificationsRepository(
      items: [notificationJson(id: 'N1', title: 'Old alert')],
      unread: 1,
    );
    final ctx = await _ctx(notifications: repo, seedUnread: 1);
    await _pump(tester, ctx);
    expect(find.text('Old alert'), findsOneWidget);
    repo.items = [notificationJson(id: 'N2', title: 'New alert')];
    repo.unread = 2;
    final indicator = tester.state<RefreshIndicatorState>(
      find.byType(RefreshIndicator),
    );
    unawaited(indicator.show());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('New alert'), findsOneWidget);
    expect(find.text('Old alert'), findsNothing);
    expect(find.bySemanticsLabel('Alerts, 2 unread'), findsOneWidget);
    await _finish(tester, ctx);
  });

  testWidgets('inbox loading skeleton and initial error retry', (tester) async {
    final repo = FakeNotificationsRepository(items: [notificationJson()]);
    final gate = Completer<void>();
    repo.pageGate = gate;
    final loadingCtx = await _ctx(notifications: repo);
    await _pump(tester, loadingCtx, settle: false);
    expect(find.text('Mark all as read'), findsNothing);
    expect(find.byType(ListView), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(GlassPanel), findsWidgets);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Listing removed'), findsOneWidget);
    await _finish(tester, loadingCtx);

    final errorRepo = FakeNotificationsRepository(items: [notificationJson()]);
    errorRepo.errors['mine'] = [const AppFailure(FailureKind.offline)];
    final errorCtx = await _ctx(notifications: errorRepo);
    await _pump(tester, errorCtx);
    expect(find.text('No internet connection'), findsOneWidget);
    expect(
      find.text('Could not load alerts. Check your connection and try again.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Listing removed'), findsOneWidget);
    await _finish(tester, errorCtx);
  });

  testWidgets(
    'inbox offline banner, refresh failure banner and load-more retry',
    (tester) async {
      final repo = FakeNotificationsRepository(
        items: [
          for (var i = 0; i < 25; i++)
            notificationJson(id: 'N$i', title: 'Alert $i'),
        ],
        unread: 25,
        perPage: 20,
      );
      final ctx = await _ctx(notifications: repo, online: false);
      await _pump(tester, ctx);
      expect(
        find.text('You are offline. Some actions need a connection.'),
        findsOneWidget,
      );
      expect(find.text('Alert 0'), findsOneWidget);
      expect(
        ctx.h.container.read(alertsInboxControllerProvider).value!.items,
        hasLength(20),
      );

      repo.errors['mine'] = [const AppFailure(FailureKind.offline)];
      await tester.drag(find.byType(ListView).first, const Offset(0, -4000));
      await tester.pumpAndSettle();
      expect(find.text('Could not load more.'), findsOneWidget);
      expect(
        ctx.h.container.read(alertsInboxControllerProvider).value!.items,
        hasLength(20),
      );
      expect(repo.queries.any((q) => q['page'] == 2), isTrue);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(
        ctx.h.container.read(alertsInboxControllerProvider).value!.items,
        hasLength(25),
      );

      await _finish(tester, ctx);
    },
  );

  testWidgets('mark all read optimistic success and failure rollback', (
    tester,
  ) async {
    final repo = FakeNotificationsRepository(
      items: [
        notificationJson(id: 'N1'),
        notificationJson(id: 'N2'),
      ],
      unread: 2,
    );
    final ctx = await _ctx(notifications: repo, seedUnread: 2);
    await _pump(tester, ctx);
    expect(find.bySemanticsLabel('Alerts, 2 unread'), findsOneWidget);
    final gate = Completer<void>();
    repo.readAllGate = gate;
    await tester.tap(find.text('Mark all as read'));
    await tester.pump();
    expect(find.text('Mark all as read'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'Alerts, \d+ unread')), findsNothing);
    expect(repo.calls.where((call) => call == 'readAll'), hasLength(1));
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('All notifications marked as read.'), findsOneWidget);
    await _finish(tester, ctx);

    final failingRepo = FakeNotificationsRepository(
      items: [
        notificationJson(id: 'N1'),
        notificationJson(id: 'N2'),
      ],
      unread: 2,
    );
    failingRepo.errors['readAll'] = [
      const AppFailure(FailureKind.server, status: 500),
    ];
    final failingCtx = await _ctx(notifications: failingRepo, seedUnread: 2);
    await _pump(tester, failingCtx);
    await tester.tap(find.text('Mark all as read'));
    await tester.pumpAndSettle();
    expect(find.text('Could not mark all as read. Try again.'), findsOneWidget);
    expect(find.text('Mark all as read'), findsOneWidget);
    expect(find.bySemanticsLabel('Alerts, 2 unread'), findsOneWidget);
    expect(
      tester.widget<AlertRow>(find.byType(AlertRow).first).item.isRead,
      isFalse,
    );
    await _finish(tester, failingCtx);
  });

  testWidgets(
    'tapping unread route target optimistically reads and navigates; read tap skips API',
    (tester) async {
      final repo = FakeNotificationsRepository(
        items: [
          notificationJson(
            id: 'N1',
            type: 'order.paid',
            title: 'Payment approved',
            body: 'Paid',
            targetId: 'O1',
          ),
        ],
        unread: 1,
      );
      final gate = Completer<void>();
      repo.markReadGate = gate;
      final ctx = await _ctx(
        notifications: repo,
        seedUnread: 1,
        initial: '/alerts',
      );
      await _pump(tester, ctx);
      await tester.tap(find.text('Payment approved'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(_uri(ctx).path, '/profile/orders/O1');
      expect(repo.calls, contains('markRead:N1'));
      expect(ctx.h.container.read(unreadCountProvider), 0);
      gate.complete();
      await tester.pumpAndSettle();

      ctx.h.container.read(routerProvider).go('/alerts');
      await tester.pumpAndSettle();
      expect(find.byType(AlertRow), findsOneWidget);
      expect(
        tester.widget<AlertRow>(find.byType(AlertRow)).item.isRead,
        isTrue,
      );
      await tester.tap(find.text('Payment approved'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(repo.calls.where((call) => call == 'markRead:N1'), hasLength(1));
      expect(_uri(ctx).path, '/profile/orders/O1');
      await _finish(tester, ctx);
    },
  );

  testWidgets(
    'stay targets, billing-disabled order, 404 removal and read failure',
    (tester) async {
      final repo = FakeNotificationsRepository(
        items: [
          notificationJson(
            id: 'N1',
            type: 'announcement',
            title: 'News update',
            body: 'No link',
            targetId: null,
            url: null,
          ),
        ],
        unread: 1,
      );
      final ctx = await _ctx(notifications: repo, seedUnread: 1);
      await _pump(tester, ctx);
      await tester.tap(find.text('News update'));
      await tester.pumpAndSettle();
      expect(_uri(ctx).path, '/alerts');
      expect(repo.calls, contains('markRead:N1'));
      expect(
        tester.widget<AlertRow>(find.byType(AlertRow)).item.isRead,
        isTrue,
      );
      await _finish(tester, ctx);

      final orderRepo = FakeNotificationsRepository(
        items: [
          notificationJson(
            id: 'N2',
            type: 'order.paid',
            title: 'Payment approved',
            targetId: 'O1',
          ),
        ],
        unread: 1,
      );
      final billingOff = await _ctx(
        notifications: orderRepo,
        billing: false,
        seedUnread: 1,
      );
      await _pump(tester, billingOff);
      await tester.tap(find.text('Payment approved'));
      await tester.pumpAndSettle();
      expect(_uri(billingOff).path, '/alerts');
      expect(find.text('Orders are not available right now.'), findsOneWidget);
      expect(
        tester.widget<AlertRow>(find.byType(AlertRow)).item.isRead,
        isTrue,
      );
      await _finish(tester, billingOff);

      final missingRepo = FakeNotificationsRepository(
        items: [
          notificationJson(
            id: 'N3',
            type: 'unknown.type',
            title: 'Gone soon',
            targetId: null,
          ),
        ],
        unread: 1,
      );
      missingRepo.errors['markRead:N3'] = [
        const AppFailure(FailureKind.notFound, status: 404, code: 'NOT_FOUND'),
      ];
      final missing = await _ctx(notifications: missingRepo, seedUnread: 1);
      await _pump(tester, missing);
      await tester.tap(find.text('Gone soon'));
      await tester.pumpAndSettle();
      expect(find.text('Gone soon'), findsNothing);
      expect(find.text('No notifications yet.'), findsOneWidget);
      expect(
        find.text('This notification is no longer available.'),
        findsOneWidget,
      );
      await _finish(tester, missing);

      final failRepo = FakeNotificationsRepository(
        items: [
          notificationJson(
            id: 'N4',
            type: 'unknown.type',
            title: 'Still unread',
            targetId: null,
          ),
        ],
        unread: 1,
      );
      failRepo.errors['markRead'] = [const AppFailure(FailureKind.offline)];
      final failing = await _ctx(notifications: failRepo, seedUnread: 1);
      await _pump(tester, failing);
      await tester.tap(find.text('Still unread'));
      await tester.pumpAndSettle();
      expect(_uri(failing).path, '/alerts');
      expect(
        tester.widget<AlertRow>(find.byType(AlertRow)).item.isRead,
        isFalse,
      );
      expect(
        find.text('Could not mark as read. Check your connection.'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Alerts, 1 unread'), findsOneWidget);
      await _finish(tester, failing);
    },
  );

  testWidgets('announcement external opens launcher or copy dialog fallback', (
    tester,
  ) async {
    final launcher = FakeUrlLauncherService(result: false);
    final repo = FakeNotificationsRepository(
      items: [
        notificationJson(
          id: 'N1',
          type: 'announcement',
          title: 'Promo',
          url: 'https://www.soneseeyar.com/promo',
        ),
      ],
      unread: 1,
    );
    final ctx = await _ctx(
      notifications: repo,
      launcher: launcher,
      seedUnread: 1,
    );
    await _pump(tester, ctx);
    await tester.tap(find.text('Promo'));
    await tester.pumpAndSettle();
    expect(launcher.opened, ['https://www.soneseeyar.com/promo']);
    expect(find.text('Open link'), findsOneWidget);
    expect(find.text('https://www.soneseeyar.com/promo'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Open link'), findsNothing);
    expect(tester.widget<AlertRow>(find.byType(AlertRow)).item.isRead, isTrue);
    await _finish(tester, ctx);
  });

  testWidgets(
    'alert settings marketing toggle saves, blocks while pending and rolls back',
    (tester) async {
      final settings = FakeSettingsRepository(marketing: true);
      final ctx = await _ctx(settings: settings, initial: '/alerts/settings');
      await _pump(tester, ctx);
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.byType(ActionBar), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);
      expect(find.text('Alert settings'), findsWidgets);
      expect(find.text('News and promotions'), findsOneWidget);
      expect(
        find.text(
          'Announcements from our team. Notifications about your listings, payments and account are always sent.',
        ),
        findsOneWidget,
      );
      expect(find.text('Always on'), findsOneWidget);
      expect(find.text('Listings'), findsOneWidget);
      expect(find.text('Orders and payments'), findsOneWidget);
      expect(find.text('Account and security'), findsOneWidget);
      expect(find.text('Device notifications'), findsOneWidget);
      expect(find.text('Allowed'), findsOneWidget);
      expect(find.byType(GlassToggle), findsOneWidget);

      final gate = Completer<void>();
      settings.updateGate = gate;
      await tester.tap(find.byType(GlassToggle));
      await tester.pump();
      var toggle = tester.widget<GlassToggle>(find.byType(GlassToggle));
      expect(toggle.value, isFalse);
      expect(toggle.enabled, isFalse);
      expect(settings.updateBodies, [
        {'marketing': false},
      ]);
      gate.complete();
      await tester.pumpAndSettle();
      toggle = tester.widget<GlassToggle>(find.byType(GlassToggle));
      expect(toggle.value, isFalse);
      expect(toggle.enabled, isTrue);
      expect(find.text('Notification settings saved.'), findsOneWidget);
      await _finish(tester, ctx);

      final failingSettings = FakeSettingsRepository(marketing: true);
      failingSettings.errors['update'] = [
        const AppFailure(FailureKind.offline),
      ];
      final failing = await _ctx(
        settings: failingSettings,
        initial: '/alerts/settings',
      );
      await _pump(tester, failing);
      await tester.tap(find.byType(GlassToggle));
      await tester.pumpAndSettle();
      toggle = tester.widget<GlassToggle>(find.byType(GlassToggle));
      expect(toggle.value, isTrue);
      expect(toggle.enabled, isTrue);
      expect(find.text('Could not save settings. Try again.'), findsOneWidget);
      await _finish(tester, failing);
    },
  );

  testWidgets('alert settings loading error retry and push permission states', (
    tester,
  ) async {
    final settings = FakeSettingsRepository();
    settings.errors['preferences'] = [const AppFailure(FailureKind.offline)];
    final errorCtx = await _ctx(
      settings: settings,
      initial: '/alerts/settings',
    );
    await _pump(tester, errorCtx);
    expect(
      find.text(
        'Could not load settings. Check your connection and try again.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('News and promotions'), findsOneWidget);
    await _finish(tester, errorCtx);

    final unavailableCtx = await _ctx(
      push: FakePushMessagingService(status: PushPermissionStatus.unavailable),
      initial: '/alerts/settings',
    );
    await _pump(tester, unavailableCtx);
    expect(
      find.text('Push notifications are not available in this build.'),
      findsOneWidget,
    );
    expect(find.text('Allow notifications'), findsNothing);
    await _finish(tester, unavailableCtx);

    final notDeterminedService = FakePushMessagingService(
      status: PushPermissionStatus.notDetermined,
      requestResult: PushPermissionStatus.authorized,
    );
    final notDeterminedCtx = await _ctx(
      push: notDeterminedService,
      initial: '/alerts/settings',
    );
    await SharedPreferencesAsync().setBool('push_permission_prompted', true);
    await _pump(tester, notDeterminedCtx);
    expect(find.text('Not enabled yet'), findsOneWidget);
    expect(find.text('Allow notifications'), findsOneWidget);
    await tester.tap(find.text('Allow notifications'));
    await tester.pumpAndSettle();
    expect(notDeterminedService.requestPermissionCalls, 1);
    expect(find.text('Allowed'), findsOneWidget);
    expect(find.text('Allow notifications'), findsNothing);
    await _finish(tester, notDeterminedCtx);

    final deniedCtx = await _ctx(
      push: FakePushMessagingService(status: PushPermissionStatus.denied),
      initial: '/alerts/settings',
    );
    await _pump(tester, deniedCtx);
    expect(find.text('Not allowed'), findsOneWidget);
    expect(
      find.text(
        'Enable notifications for Sone See Yar in your device Settings.',
      ),
      findsOneWidget,
    );
    expect(find.text('Allow notifications'), findsOneWidget);
    await _finish(tester, deniedCtx);
  });

  testWidgets('bottom nav badge caps at 99+, hides at zero and guest', (
    tester,
  ) async {
    final ctx = await _ctx(initial: '/alerts');
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> pumpBar() async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: ctx.h.container,
          child: const MaterialApp(
            home: Scaffold(bottomNavigationBar: ActionBar(index: 3)),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final unread = ctx.h.container.read(unreadCountProvider.notifier);
    unread.seed(5);
    await pumpBar();
    expect(
      find.descendant(of: find.byType(ActionBar), matching: find.text('5')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Alerts, 5 unread'), findsOneWidget);

    unread.seed(120);
    await tester.pump();
    expect(
      find.descendant(of: find.byType(ActionBar), matching: find.text('99+')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Alerts, 120 unread'), findsOneWidget);

    unread.seed(0);
    await tester.pump();
    expect(
      find.descendant(of: find.byType(ActionBar), matching: find.text('99+')),
      findsNothing,
    );
    expect(find.bySemanticsLabel('Alerts'), findsOneWidget);

    await ctx.h.container
        .read(sessionProvider.notifier)
        .expire(reason: 'session_expired');
    unread.seed(7);
    await tester.pump();
    expect(
      find.descendant(of: find.byType(ActionBar), matching: find.text('7')),
      findsNothing,
    );
    expect(find.bySemanticsLabel('Alerts'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('foreground banner shows, resolves via View and auto-dismisses', (
    tester,
  ) async {
    final repo = FakeNotificationsRepository(
      items: [notificationJson(id: 'N1')],
      unread: 1,
    );
    final ctx = await _ctx(notifications: repo, seedUnread: 1);
    await _pump(tester, ctx);
    ctx.push.emitForeground(
      const PushPayload(
        type: 'listing.removed',
        id: 'L1',
        notificationId: 'N1',
        title: 'Listing removed',
        body: 'Removed by our team',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Listing removed'), findsWidgets);
    expect(find.text('Removed by our team'), findsOneWidget);
    expect(find.text('View'), findsOneWidget);
    expect(find.bySemanticsLabel('Dismiss'), findsOneWidget);

    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('markRead:N1'));
    expect(_uri(ctx).path, '/profile');
    expect(_uri(ctx).queryParameters['tab'], 'rejected');
    expect(ctx.h.container.read(unreadCountProvider), 0);

    ctx.h.container.read(routerProvider).go('/alerts');
    await tester.pumpAndSettle();
    ctx.push.emitForeground(
      const PushPayload(
        type: 'order.paid',
        id: 'O1',
        notificationId: 'N2',
        title: 'Payment approved',
        body: 'Auto dismiss test',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Auto dismiss test'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Auto dismiss test'), findsNothing);
    await _finish(tester, ctx);
  });

  testWidgets(
    'chat push is not shown in inbox banner and disabled chat notice stays',
    (tester) async {
      final ctx = await _ctx(initial: '/alerts', chat: false);
      await _pump(tester, ctx);
      ctx.push.emitForeground(
        const PushPayload(
          type: 'chat.message',
          id: 'C1',
          conversationId: 'C1',
          title: 'Alice',
          body: 'Hello',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsNothing);
      expect(ctx.h.container.read(inAppNoticeProvider), isNull);

      ctx.push.emitOpened(
        const PushPayload(
          type: 'chat.message',
          id: 'C1',
          conversationId: 'C1',
          title: 'Alice',
          body: 'Hello',
        ),
      );
      await tester.pumpAndSettle();
      expect(_uri(ctx).path, '/alerts');
      expect(find.text('Chat is temporarily unavailable.'), findsOneWidget);
      await _finish(tester, ctx);
    },
  );

  testWidgets('deep link routing integration and guest redirect for alerts', (
    tester,
  ) async {
    final repo = FakeNotificationsRepository(
      items: [
        notificationJson(
          id: 'N1',
          type: 'listing.removed',
          title: 'Listing removed',
          targetId: 'L1',
        ),
        notificationJson(
          id: 'N2',
          type: 'featured.started',
          title: 'Featured started',
          targetId: 'L2',
        ),
        notificationJson(
          id: 'N3',
          type: 'announcement',
          title: 'Terms update',
          targetId: null,
          url: '/pages/terms',
        ),
      ],
      unread: 3,
    );
    final ctx = await _ctx(notifications: repo, seedUnread: 3);
    await _pump(tester, ctx);
    await tester.tap(find.text('Listing removed'));
    await tester.pumpAndSettle();
    expect(_uri(ctx).path, '/profile');
    expect(_uri(ctx).queryParameters['tab'], 'rejected');

    ctx.h.container.read(routerProvider).go('/alerts');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Featured started'));
    await tester.pumpAndSettle();
    expect(_uri(ctx).path, '/listings/L2');

    ctx.h.container.read(routerProvider).go('/alerts');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terms update'));
    await tester.pumpAndSettle();
    expect(_uri(ctx).path, '/pages/terms');
    await _finish(tester, ctx);

    final guestCtx = await _ctx(initial: '/alerts');
    await guestCtx.h.container.read(sessionProvider.notifier).clear();
    await _pump(tester, guestCtx);
    expect(_uri(guestCtx).path, '/login');
    expect(_uri(guestCtx).queryParameters['next'], '/alerts');
    await _finish(tester, guestCtx);
  });

  testWidgets('guest push to a private target redirects to login with next', (
    tester,
  ) async {
    final ctx = await _ctx(initial: '/profile');
    await ctx.h.container.read(sessionProvider.notifier).clear();
    await _pump(tester, ctx);
    expect(_uri(ctx).path, '/profile');
    ctx.push.emitOpened(const PushPayload(type: 'order.paid', id: 'O9'));
    await tester.pumpAndSettle();
    expect(_uri(ctx).path, '/login');
    expect(_uri(ctx).queryParameters['next'], '/profile/orders/O9');
    await _finish(tester, ctx);
  });

  testWidgets(
    'language switch refetches inbox copy and dark/reduced motion render',
    (tester) async {
      final repo = FakeNotificationsRepository(
        items: [notificationJson(id: 'N1', title: 'English title')],
        unread: 1,
      );
      final ctx = await _ctx(notifications: repo, seedUnread: 1);
      await _pump(tester, ctx);
      expect(find.text('English title'), findsOneWidget);
      final fetchesBefore = repo.calls.where((c) => c == 'mine:1').length;
      repo.items = [notificationJson(id: 'N1', title: 'မြန်မာ ခေါင်းစဉ်')];
      await ctx.h.container.read(languageProvider.notifier).setLocale('my');
      await tester.pumpAndSettle();
      expect(find.text('မြန်မာ ခေါင်းစဉ်'), findsOneWidget);
      expect(find.text('အသိပေးချက်'), findsNWidgets(2));
      expect(
        repo.calls.where((c) => c == 'mine:1').length,
        greaterThan(fetchesBefore),
      );
      await _finish(tester, ctx);

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final darkCtx = await _ctx(notifications: repo, seedUnread: 1);
      await darkCtx.h.container.read(themeModeProvider.notifier).setDark(true);
      await _pump(tester, darkCtx);
      final element = tester.element(find.byType(NotificationsPage));
      expect(Theme.of(element).brightness, Brightness.dark);
      expect(AppPalette.of(element).isDark, isTrue);
      expect(find.byType(BackdropFilter), findsWidgets);
      darkCtx.push.emitForeground(
        const PushPayload(
          type: 'listing.removed',
          id: 'L1',
          title: 'Reduced motion',
          body: 'Banner',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Reduced motion'), findsWidgets);
      expect(tester.takeException(), isNull);
      await _finish(tester, darkCtx);
    },
  );
}
