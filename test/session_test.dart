import 'package:flutter/widgets.dart';
import 'package:sone_see_yar/app/app.dart';
import 'package:sone_see_yar/core/network/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/core/network/interceptors/auth_interceptor.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/core/storage/token_store.dart';
import 'package:sone_see_yar/app/router/app_router.dart';
import 'package:sone_see_yar/features/auth/application/controllers/auth_controller.dart';
import 'package:sone_see_yar/features/auth/application/providers/auth_providers.dart';
import 'package:sone_see_yar/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:sone_see_yar/features/auth/domain/entities/login_input.dart';
import 'package:sone_see_yar/features/auth/application/services/push_token_sync.dart';

class MemoryStore implements TokenStore {
  String? value;
  @override
  Future<void> save(String? token) async {
    value = token;
  }

  @override
  Future<String?> read() async => value;
}

class FakePushSync implements PushTokenSync {
  int syncs = 0;
  int resets = 0;
  @override
  Future<void> syncAfterAuth() async {
    syncs++;
  }

  @override
  Future<void> onTokenRefresh(String token) async {}
  @override
  void reset() => resets++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Bearer stays on private requests and 401 expires the current session',
    () async {
      String? token = 'local-test';
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/'));
      addTearDown(dio.close);
      dio.interceptors.add(
        AuthInterceptor(() => token, () async {
          token = null;
        }),
      );
      final headers = <Object?>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            headers.add(o.headers['Authorization']);
            if (o.path == 'me' || o.path == 'me/google') {
              h.reject(
                DioException(
                  requestOptions: o,
                  response: Response(
                    requestOptions: o,
                    statusCode: 401,
                    data: o.path == 'me/google'
                        ? {
                            'error': {'code': 'GOOGLE_TOKEN_INVALID'},
                          }
                        : null,
                  ),
                ),
                true,
              );
            } else {
              h.resolve(
                Response(
                  requestOptions: o,
                  data: {'success': true, 'data': []},
                ),
              );
            }
          },
        ),
      );
      final source = RemoteSource(dio);
      await source.send(ApiEndpoint.categoriesAll);
      final unauthorized = isA<AppFailure>().having(
        (e) => e.kind,
        'kind',
        FailureKind.unauthorized,
      );
      await expectLater(
        source.send(ApiEndpoint.profileGoogle, body: {'id_token': 'invalid'}),
        throwsA(unauthorized),
      );
      expect(token, 'local-test');
      await expectLater(
        source.send(ApiEndpoint.profileMe),
        throwsA(unauthorized),
      );
      expect(token, isNull);
      await expectLater(
        source.send(ApiEndpoint.profileMe),
        throwsA(unauthorized),
      );
      expect(headers, [null, 'Bearer local-test', 'Bearer local-test']);
    },
  );
  testWidgets(
    'Session persists, redirects to the protected route, and clears on logout',
    (tester) async {
      final store = MemoryStore();
      final push = FakePushSync();
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/'));
      addTearDown(dio.close);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            final Object data = o.path == 'auth/login'
                ? {
                    'access_token': 'test',
                    'token_type': 'Bearer',
                    'expires_after_inactive_days': 90,
                    'user': {
                      'id': '01JD3K8Q2XAB12CD34EF56GH78',
                      'name': 'Ko Aung',
                      'phone': '+959791234567',
                      'phone_verified_at': '2026-11-17T08:30:00+00:00',
                      'email': null,
                      'account_type': 'individual',
                      'account_type_label': 'Individual',
                      'locale': 'en',
                      'avatar': null,
                      'is_verified': false,
                      'status': 'active',
                      'status_label': 'Active',
                      'member_since': '2026-11-17T08:30:00+00:00',
                      'last_login_at': '2026-11-18T02:00:00+00:00',
                      'unread_notifications': 0,
                    },
                  }
                : [];
            h.resolve(
              Response(
                requestOptions: o,
                data: {'success': true, 'data': data},
              ),
            );
          },
        ),
      );
      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(dio),
          tokenStoreProvider.overrideWithValue(store),
          authRepositoryProvider.overrideWithValue(
            AuthRepositoryImpl(RemoteSource(dio)),
          ),
          pushTokenSyncProvider.overrideWithValue(push),
          deviceRegistrarProvider.overrideWithValue(
            ApiDeviceRegistrar(RemoteSource(dio)),
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SoneSeeYarApp(),
        ),
      );
      await tester.pumpAndSettle();
      final router = container.read(routerProvider);
      router.go('/favorites');
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/login');
      final auth = container.read(authControllerProvider.notifier);
      final invalid = expectLater(
        auth.login(
          const LoginInput(
            phone: '',
            password: '',
            deviceName: 'Sone See Yar android',
            platform: 'android',
            appVersion: '1.0.0',
          ),
        ),
        throwsA(isA<AppFailure>()),
      );
      await tester.pumpAndSettle();
      await invalid;
      expect(container.read(authControllerProvider).hasError, isTrue);
      final login = auth.login(
        const LoginInput(
          phone: '09791234567',
          password: 'demo',
          deviceName: 'Sone See Yar android',
          platform: 'android',
          appVersion: '1.0.0',
        ),
      );
      await tester.pumpAndSettle();
      await login;
      await tester.pumpAndSettle();
      expect(store.value, 'test');
      expect(
        container.read(sessionProvider).status,
        SessionStatus.authenticated,
      );
      expect(router.routerDelegate.currentConfiguration.uri.path, '/favorites');
      final logout = auth.logout();
      await tester.pumpAndSettle();
      await logout;
      await tester.pumpAndSettle();
      expect(store.value, isNull);
      expect(container.read(sessionProvider).status, SessionStatus.guest);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/login');
      expect(
        router
            .routerDelegate
            .currentConfiguration
            .uri
            .queryParameters['reason'],
        'logged_out',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );
}
