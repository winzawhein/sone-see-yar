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

class MemoryStore implements TokenStore {
  String? value;
  @override
  Future<void> save(String? token) async {
    value = token;
  }

  @override
  Future<String?> read() async => value;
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
            if (o.path == 'me') {
              h.reject(
                DioException(
                  requestOptions: o,
                  response: Response(requestOptions: o, statusCode: 401),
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
        source.send(ApiEndpoint.profileMe),
        throwsA(unauthorized),
      );
      expect(token, isNull);
      await expectLater(
        source.send(ApiEndpoint.profileMe),
        throwsA(unauthorized),
      );
      expect(headers, [null, 'Bearer local-test']);
    },
  );
  testWidgets(
    'Session persists, redirects to the protected route, and clears on logout',
    (tester) async {
      final store = MemoryStore();
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/'));
      addTearDown(dio.close);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            h.resolve(
              Response(
                requestOptions: o,
                data: {
                  'success': true,
                  'data': o.path == 'auth/login'
                      ? {'access_token': 'test'}
                      : [],
                },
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
      await auth.login('', '');
      expect(container.read(authControllerProvider).hasError, isTrue);
      final login = auth.login('09', 'demo');
      await tester.pumpAndSettle();
      await login;
      await tester.pumpAndSettle();
      expect(store.value, 'test');
      expect(router.routerDelegate.currentConfiguration.uri.path, '/favorites');
      final logout = auth.logout();
      await tester.pumpAndSettle();
      await logout;
      await tester.pumpAndSettle();
      expect(store.value, isNull);
      expect(container.read(sessionProvider), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    },
  );
}
