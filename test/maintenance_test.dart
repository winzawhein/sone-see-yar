import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/network/api_client.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';
import 'package:sone_see_yar/features/pages/domain/entities/static_page.dart';
import 'package:sone_see_yar/features/system/application/controllers/maintenance_controller.dart';
import 'package:sone_see_yar/features/system/application/providers/system_providers.dart';
import 'package:sone_see_yar/features/system/domain/repositories/system_repository.dart';
import 'package:sone_see_yar/features/system/presentation/pages/maintenance_screen.dart';
import 'package:sone_see_yar/features/system/presentation/widgets/maintenance_host.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

class _FakeSystemRepository implements SystemRepository {
  _FakeSystemRepository(this._handler);

  final Future<Payload> Function() _handler;
  int calls = 0;

  @override
  Future<Payload> configuration({Fields query = const {}}) {
    calls++;
    return _handler();
  }
}

Payload _config({required bool enabled, String message = '', String? endsAt}) =>
    Payload({
      'maintenance': {
        'enabled': enabled,
        'message': message,
        'ends_at': endsAt,
      },
    });

Widget _hostApp([Locale locale = const Locale('en')]) => MaterialApp(
  locale: locale,
  supportedLocales: const [Locale('en'), Locale('my'), Locale('zh')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: const MediaQuery(
    data: MediaQueryData(disableAnimations: true),
    child: Stack(children: [Text('app'), MaintenanceHost()]),
  ),
);

void main() {
  test('AppConfig parses maintenance settings and defaults when missing', () {
    final enabled = AppConfig.fromJson({
      'maintenance': {
        'enabled': true,
        'message': 'Back at 10:00',
        'ends_at': '2026-12-22T10:00:00+00:00',
      },
    });
    expect(enabled.maintenance.enabled, isTrue);
    expect(enabled.maintenance.message, 'Back at 10:00');
    expect(enabled.maintenance.endsAt?.toUtc(), DateTime.utc(2026, 12, 22, 10));

    final missing = AppConfig.fromJson(const <String, dynamic>{});
    expect(missing.maintenance.enabled, isFalse);
    expect(missing.maintenance.message, isNull);
    expect(missing.maintenance.endsAt, isNull);
  });

  test(
    '503 MAINTENANCE opens maintenance state but CHAT_DISABLED does not',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1/'));
      addTearDown(dio.close);
      Object body(
        String code,
        String message, [
        Map<String, dynamic> details = const {},
      ]) => {
        'success': false,
        'message': message,
        'error': {'code': code, 'details': details},
      };
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path == 'me/conversations') {
              handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(
                    requestOptions: options,
                    statusCode: 503,
                    data: body(
                      'CHAT_DISABLED',
                      'Chat is temporarily unavailable.',
                    ),
                  ),
                ),
                true,
              );
              return;
            }
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(
                  requestOptions: options,
                  statusCode: 503,
                  data: body('MAINTENANCE', 'Back at 10:00', {
                    'ends_at': '2026-12-22T10:00:00+00:00',
                  }),
                ),
              ),
              true,
            );
          },
        ),
      );
      final container = ProviderContainer(
        overrides: [apiClientProvider.overrideWithValue(dio)],
      );
      addTearDown(container.dispose);
      final source = container.read(remoteSourceProvider);

      await expectLater(
        source.send(ApiEndpoint.chatConversations),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'CHAT_DISABLED'),
        ),
      );
      expect(container.read(maintenanceProvider).active, isFalse);

      await expectLater(
        source.send(ApiEndpoint.categoriesAll),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'MAINTENANCE')),
      );
      final state = container.read(maintenanceProvider);
      expect(state.active, isTrue);
      expect(state.message, 'Back at 10:00');
      expect(state.endsAt?.toUtc(), DateTime.utc(2026, 12, 22, 10));
    },
  );

  testWidgets(
    'config maintenance shows notice and retry waits then clears it',
    (tester) async {
      Completer<Payload>? gate;
      var calls = 0;
      final repo = _FakeSystemRepository(() {
        if (calls++ == 0) {
          return Future.value(_config(enabled: true, message: 'Back at 10:00'));
        }
        gate = Completer<Payload>();
        return gate!.future;
      });
      final container = ProviderContainer(
        overrides: [systemRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: _hostApp()),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MaintenanceScreen), findsOneWidget);
      expect(find.text('Our shop is under maintenance'), findsOneWidget);
      expect(find.text('Back at 10:00'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(find.text('Checking…'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      expect(calls, 2);

      gate!.complete(_config(enabled: false));
      await tester.pumpAndSettle();
      expect(find.byType(MaintenanceScreen), findsNothing);
      expect(find.text('app'), findsOneWidget);
    },
  );

  testWidgets('Myanmar locale shows the Burmese copy and default message', (
    tester,
  ) async {
    final repo = _FakeSystemRepository(
      () async => _config(enabled: true, message: '   '),
    );
    final container = ProviderContainer(
      overrides: [systemRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: _hostApp(const Locale('my')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ဆိုင်ကို ခဏ ပြင်ဆင်နေပါတယ်'), findsOneWidget);
    expect(
      find.text(
        'ပိုကောင်းအောင် Server ကို ပြုပြင်နေပါတယ်။ ခဏနေမှ ပြန်ဝင်ကြည့်ပေးပါ။',
      ),
      findsOneWidget,
    );
    expect(find.text('ထပ်ကြိုးစားမယ်'), findsOneWidget);
  });

  testWidgets('failed retry keeps the notice and reports a connection error', (
    tester,
  ) async {
    var calls = 0;
    final repo = _FakeSystemRepository(() {
      if (calls++ == 0) {
        return Future.value(_config(enabled: true, message: 'Back at 10:00'));
      }
      return Future<Payload>.error(const AppFailure(FailureKind.offline));
    });
    final container = ProviderContainer(
      overrides: [systemRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: _hostApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(MaintenanceScreen), findsOneWidget);
    expect(find.text('Back at 10:00'), findsOneWidget);
    expect(
      find.text('Still can’t connect. Please try again shortly.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets(
    '503 maintenance state overlays the app with the server message',
    (tester) async {
      final repo = _FakeSystemRepository(() async => _config(enabled: false));
      final container = ProviderContainer(
        overrides: [systemRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: _hostApp()),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MaintenanceScreen), findsNothing);

      container
          .read(maintenanceProvider.notifier)
          .show(message: 'Back at 10:00');
      await tester.pumpAndSettle();
      expect(find.byType(MaintenanceScreen), findsOneWidget);
      expect(find.text('Back at 10:00'), findsOneWidget);
    },
  );

  testWidgets('maintenance ends_at shows a live countdown', (tester) async {
    final endsAt = DateTime.now().toUtc().add(
      const Duration(hours: 2, minutes: 3, seconds: 4),
    );
    final repo = _FakeSystemRepository(
      () async => _config(
        enabled: true,
        message: 'Back soon',
        endsAt: endsAt.toIso8601String(),
      ),
    );
    final container = ProviderContainer(
      overrides: [systemRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: _hostApp()),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byType(MaintenanceScreen), findsOneWidget);
    expect(find.text('Hours'), findsOneWidget);
    expect(find.text('Minutes'), findsOneWidget);
    expect(find.text('Seconds'), findsOneWidget);
    expect(find.textContaining('Back at '), findsOneWidget);
    expect(find.text('02'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pump();
  });

  testWidgets('countdown reaching zero retries config automatically', (
    tester,
  ) async {
    var calls = 0;
    final repo = _FakeSystemRepository(() async {
      if (calls++ == 0) {
        return _config(
          enabled: true,
          message: 'Back soon',
          endsAt: DateTime.now()
              .toUtc()
              .add(const Duration(milliseconds: 30))
              .toIso8601String(),
        );
      }
      return _config(enabled: false);
    });
    final container = ProviderContainer(
      overrides: [systemRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: _hostApp()),
    );
    await tester.pump();
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.byType(MaintenanceScreen), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pump();
  });
}
