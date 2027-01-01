import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/errors/failure_mapper.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/interceptors/auth_interceptor.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';
import 'package:sone_see_yar/features/auth/application/services/push_token_sync.dart';
import 'package:sone_see_yar/features/auth/data/models/auth_dtos.dart';
import 'package:sone_see_yar/features/auth/data/models/region_tree_dto.dart';
import 'package:sone_see_yar/features/auth/domain/entities/login_input.dart';
import 'package:sone_see_yar/features/auth/domain/entities/register_input.dart';
import 'package:sone_see_yar/features/auth/domain/repositories/device_registrar.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

Map<String, dynamic> userJson({String name = 'Ko Aung'}) => {
  'id': '01JD3K8Q2XAB12CD34EF56GH78',
  'name': name,
  'phone': '+959791234567',
  'phone_verified_at': '2026-11-17T08:30:00+00:00',
  'email': null,
  'account_type': 'individual',
  'account_type_label': 'Individual',
  'locale': 'my',
  'avatar': null,
  'is_verified': false,
  'status': 'active',
  'status_label': 'Active',
  'member_since': '2026-11-17T08:30:00+00:00',
  'last_login_at': '2026-11-18T02:00:00+00:00',
  'unread_notifications': 0,
};

class RecordingRegistrar implements DeviceRegistrar {
  final calls = <({String fcm, String platform, String version})>[];
  bool fail = false;
  @override
  Future<void> registerPushDevice({
    required String fcmToken,
    required String platform,
    required String appVersion,
  }) async {
    calls.add((fcm: fcmToken, platform: platform, version: appVersion));
    if (fail) throw const AppFailure(FailureKind.offline);
  }
}

class FakeMessaging implements PushMessaging {
  String? token;
  @override
  Future<String?> requestToken() async => token;
}

void main() {
  group('Auth DTO parsing', () {
    test('parses auth session and current user', () {
      final session = AuthDtos.authSession(
        Payload({
          'access_token': 'token-1',
          'token_type': 'Bearer',
          'expires_after_inactive_days': 90,
          'user': userJson(),
        }),
      );
      expect(session.accessToken, 'token-1');
      expect(session.expiresAfterInactiveDays, 90);
      expect(session.user.name, 'Ko Aung');
      expect(session.user.phone, '+959791234567');
      expect(session.user.isBusiness, isFalse);
    });

    test('parses OTP challenge, verification tokens and device', () {
      final otp = AuthDtos.otpChallenge(
        const Payload({
          'phone': '+959791234567',
          'expires_in': 300,
          'resend_after': 60,
        }),
      );
      expect(otp.resendAfter, 60);
      final emailOtp = AuthDtos.otpChallenge(
        const Payload({'expires_in': 600, 'resend_after': 60}),
      );
      expect(emailOtp.phone, isNull);
      expect(emailOtp.email, isNull);
      expect(emailOtp.expiresIn, 600);
      expect(emailOtp.resendAfter, 60);
      expect(
        AuthDtos.verificationToken(
          const Payload({'registration_token': 'abc', 'expires_in': 900}),
          tokenKey: 'registration_token',
        ).token,
        'abc',
      );
      expect(
        AuthDtos.verificationToken(
          const Payload({'reset_token': 'xyz', 'expires_in': 900}),
          tokenKey: 'reset_token',
        ).expiresIn,
        900,
      );
      final device = AuthDtos.device(
        const Payload({
          'id': 'd1',
          'device_name': 'Sone See Yar android',
          'platform': 'android',
          'app_version': '1.0.0',
          'push_enabled': true,
          'is_current': true,
          'last_seen_at': '2026-11-18T02:00:00+00:00',
          'created_at': '2026-11-17T08:30:00+00:00',
        }),
      );
      expect(device.platform, 'android');
      expect(device.pushEnabled, isTrue);
    });

    test('parses email-only user with null phone and new profile flags', () {
      final user = AuthDtos.currentUser({
        ...userJson(),
        'phone': null,
        'email': 'aung@example.com',
        'pending_email': 'new@example.com',
        'email_verified_at': '2026-11-17T08:30:00+00:00',
        'has_password': true,
        'google_linked': true,
      });
      expect(user.phone, isNull);
      expect(user.email, 'aung@example.com');
      expect(user.pendingEmail, 'new@example.com');
      expect(user.emailVerifiedAt, isNotNull);
      expect(user.hasPassword, isTrue);
      expect(user.googleLinked, isTrue);
    });

    test('missing or wrong-type fields become invalidResponse', () {
      expect(
        () => AuthDtos.authSession(const Payload({'access_token': 'x'})),
        throwsA(
          isA<AppFailure>().having(
            (e) => e.kind,
            'kind',
            FailureKind.invalidResponse,
          ),
        ),
      );
      final broken = userJson()..['unread_notifications'] = 'zero';
      expect(
        () => AuthDtos.currentUser(broken),
        throwsA(
          isA<AppFailure>().having(
            (e) => e.kind,
            'kind',
            FailureKind.invalidResponse,
          ),
        ),
      );
      expect(
        () => AuthDtos.otpChallenge(const Payload({'phone': 'x'})),
        throwsA(isA<AppFailure>()),
      );
    });

    test('request builders include platform/version and keep extras out', () {
      final emailLogin = AuthDtos.loginRequest(
        const LoginInput(email: ' Aung@Example.com ', password: 'secret-pass'),
      );
      expect(emailLogin['email'], 'aung@example.com');
      expect(emailLogin.containsKey('phone'), isFalse);
      final phoneLogin = AuthDtos.loginRequest(
        const LoginInput(phone: '+959791234567', password: 'secret-pass'),
      );
      expect(phoneLogin['phone'], '+959791234567');
      expect(phoneLogin.containsKey('email'), isFalse);
      final google = AuthDtos.googleLoginRequest(
        idToken: 'firebase-id-token',
        deviceName: 'Sone See Yar android',
        platform: 'android',
        appVersion: '1.0.0',
      );
      expect(google['id_token'], 'firebase-id-token');
      expect(google['device_name'], 'Sone See Yar android');
      expect(google['platform'], 'android');
      expect(google['app_version'], '1.0.0');
      final emailShop = AuthDtos.shopExtrasRequest(
        const ShopExtrasInput(
          name: 'Shop',
          address: 'No. 12',
          phones: [],
          descriptionLocale: 'en',
          openingHours: 'Mon–Sat',
        ),
      );
      expect(emailShop.containsKey('phones'), isFalse);
      expect(emailShop['opening_hours'], 'Mon–Sat');

      final business = AuthDtos.registerRequest(
        RegisterInput(
          registrationToken: 'a' * 64,
          name: 'Shop',
          password: 'secret-pass',
          passwordConfirmation: 'secret-pass',
          accountType: AccountTypes.business,
          address: 'No. 12',
          township: 'chanayethazan',
          locale: 'my',
          deviceName: 'Sone See Yar ios',
          platform: 'ios',
          appVersion: '1.0.0',
          openingHours: 'Mon–Sat',
          description: 'Phones',
        ),
      );
      expect(business['platform'], 'ios');
      expect(business['app_version'], '1.0.0');
      expect(business['device_name'], 'Sone See Yar ios');
      expect(business['account_type'], 'business');
      expect(business['address'], 'No. 12');
      expect(business['township'], 'chanayethazan');
      expect(business.containsKey('opening_hours'), isFalse);
      expect(business.containsKey('description'), isFalse);

      final individual = AuthDtos.registerRequest(
        RegisterInput(
          registrationToken: 'a' * 64,
          name: 'Ko Aung',
          password: 'secret-pass',
          passwordConfirmation: 'secret-pass',
          address: 'ignored',
          township: 'ignored',
          deviceName: 'Sone See Yar android',
          platform: 'android',
          appVersion: '1.0.0',
        ),
      );
      expect(individual.containsKey('address'), isFalse);
      expect(individual.containsKey('township'), isFalse);

      final shop = AuthDtos.shopExtrasRequest(
        const ShopExtrasInput(
          name: 'Shop',
          address: 'No. 12',
          township: 'chanayethazan',
          phones: ['+959791234567'],
          descriptionLocale: 'en',
          descriptionText: 'Phones',
          openingHours: 'Mon–Sat',
        ),
      );
      expect(shop['phones'], ['+959791234567']);
      expect(shop['description'], {'en': 'Phones'});
      expect(shop['opening_hours'], 'Mon–Sat');
    });

    test('parses typed region tree', () {
      final tree = parseRegionTree([
        {
          'id': 1,
          'slug': 'yangon',
          'name': 'Yangon',
          'districts': [
            {
              'id': 2,
              'slug': 'yangon-district',
              'name': 'Yangon',
              'townships': [
                {'id': 3, 'slug': 'chanayethazan', 'name': 'Chanayethazan'},
              ],
            },
          ],
        },
      ]);
      expect(
        tree.single.districts.single.townships.single.slug,
        'chanayethazan',
      );
      expect(
        () => parseRegionTree({'not': 'list'}),
        throwsA(isA<AppFailure>()),
      );
    });
  });

  group('Failure mapping and network errors', () {
    test('maps validation fields, retry_after and attempts remaining', () {
      const validation = AppFailure(
        FailureKind.validation,
        status: 422,
        code: 'VALIDATION_ERROR',
        message: 'The given data was invalid.',
        details: {
          'phone': ['Invalid phone'],
          'password': ['Too short'],
        },
      );
      final mapped = mapFailure(validation);
      expect(mapped.fieldErrors['phone'], ['Invalid phone']);
      expect(mapped.formMessage, 'The given data was invalid.');
      expect(mapped.startsOverFlow, isFalse);

      const otp = AppFailure(
        FailureKind.validation,
        status: 422,
        code: 'OTP_INVALID',
        message: 'The verification code is incorrect.',
        details: {'attempts_remaining': 4},
      );
      final otpMapped = mapFailure(otp);
      expect(otpMapped.attemptsRemaining, 4);
      expect(otpMapped.formMessage, contains('4 attempts remaining'));

      const token = AppFailure(
        FailureKind.validation,
        status: 422,
        code: 'TOKEN_INVALID',
      );
      expect(mapFailure(token).startsOverFlow, isTrue);
    });

    test('RemoteSource preserves server message/code/details/status', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1/'));
      addTearDown(dio.close);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(
                  requestOptions: options,
                  statusCode: 429,
                  headers: Headers.fromMap({
                    'retry-after': ['42'],
                  }),
                  data: {
                    'success': false,
                    'message': 'Please wait before requesting another code.',
                    'error': {
                      'code': 'OTP_COOLDOWN',
                      'details': {'retry_after': 42},
                    },
                  },
                ),
              ),
              true,
            );
          },
        ),
      );
      try {
        await RemoteSource(dio).send(ApiEndpoint.authSendRegistrationOtp);
        fail('Expected AppFailure');
      } on AppFailure catch (failure) {
        expect(failure.kind, FailureKind.rateLimited);
        expect(failure.status, 429);
        expect(failure.code, 'OTP_COOLDOWN');
        expect(failure.message, 'Please wait before requesting another code.');
        expect(failure.retryAfter, 42);
        expect(failure.details, {'retry_after': 42});
      }
    });

    test('RemoteSource maps offline and invalid response', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1/'));
      addTearDown(dio.close);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path == 'config') {
              handler.resolve(
                Response(requestOptions: options, statusCode: 200, data: 'bad'),
              );
            } else {
              handler.reject(DioException(requestOptions: options), true);
            }
          },
        ),
      );
      final source = RemoteSource(dio);
      await expectLater(
        source.send(ApiEndpoint.authLogin),
        throwsA(
          isA<AppFailure>().having((e) => e.kind, 'kind', FailureKind.offline),
        ),
      );
      await expectLater(
        source.send(ApiEndpoint.systemConfiguration),
        throwsA(
          isA<AppFailure>().having(
            (e) => e.kind,
            'kind',
            FailureKind.invalidResponse,
          ),
        ),
      );
    });
  });

  group('Auth interceptor', () {
    test(
      '401 on public login does not expire; suspended private 403 does',
      () async {
        String? token = 'token-1';
        final events = <({String? reason, String? next, String? message})>[];
        final dio = Dio(
          BaseOptions(baseUrl: 'https://example.invalid/api/v1/'),
        );
        addTearDown(dio.close);
        dio.interceptors.add(
          AuthInterceptor(
            () => token,
            () async {},
            onExpire: ({next, reason, message}) async {
              events.add((reason: reason, next: next, message: message));
              token = null;
            },
            currentLocation: () => '/favorites',
          ),
        );
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path == 'auth/login') {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    response: Response(
                      requestOptions: options,
                      statusCode: 401,
                      data: {
                        'success': false,
                        'message': 'The phone number or password is incorrect.',
                        'error': {'code': 'INVALID_CREDENTIALS', 'details': {}},
                      },
                    ),
                  ),
                  true,
                );
                return;
              }
              if (options.path == 'me' && token == 'token-2') {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    response: Response(
                      requestOptions: options,
                      statusCode: 401,
                      data: {
                        'success': false,
                        'message': 'Unauthenticated.',
                        'error': {'code': 'UNAUTHENTICATED', 'details': {}},
                      },
                    ),
                  ),
                  true,
                );
                return;
              }
              if (options.path == 'me') {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    response: Response(
                      requestOptions: options,
                      statusCode: 403,
                      data: {
                        'success': false,
                        'message': 'Your account has been suspended.',
                        'error': {'code': 'ACCOUNT_SUSPENDED', 'details': {}},
                      },
                    ),
                  ),
                  true,
                );
                return;
              }
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {'success': true, 'data': []},
                ),
              );
            },
          ),
        );
        final source = RemoteSource(dio);

        await expectLater(
          source.send(
            ApiEndpoint.authLogin,
            body: {'phone': '+959791234567', 'password': 'wrong'},
          ),
          throwsA(
            isA<AppFailure>().having(
              (e) => e.code,
              'code',
              'INVALID_CREDENTIALS',
            ),
          ),
        );
        expect(events, isEmpty);
        expect(token, 'token-1');

        await expectLater(
          source.send(ApiEndpoint.profileMe),
          throwsA(
            isA<AppFailure>().having(
              (e) => e.code,
              'code',
              'ACCOUNT_SUSPENDED',
            ),
          ),
        );
        expect(events.single.reason, 'suspended');
        expect(events.single.message, 'Your account has been suspended.');
        expect(token, isNull);

        token = 'token-2';
        await expectLater(
          source.send(ApiEndpoint.profileMe),
          throwsA(
            isA<AppFailure>().having((e) => e.code, 'code', 'UNAUTHENTICATED'),
          ),
        );
        expect(events.last.reason, 'session_expired');
        expect(events.last.next, '/favorites');
        expect(token, isNull);
      },
    );

    test('private requests require HTTPS configured origin', () async {
      String? token = 'token-1';
      var expired = false;
      final dio = Dio(BaseOptions(baseUrl: 'http://example.invalid/api/v1/'));
      addTearDown(dio.close);
      dio.interceptors.add(
        AuthInterceptor(() => token, () async => expired = true),
      );
      await expectLater(
        RemoteSource(dio).send(ApiEndpoint.profileMe),
        throwsA(isA<AppFailure>()),
      );
      expect(expired, isFalse);
    });
  });

  group('Push token sync', () {
    test(
      'registers once per token and auth identity, retries after reset',
      () async {
        final messaging = FakeMessaging()..token = 'fcm-1';
        final registrar = RecordingRegistrar();
        String? authToken = 'session-1';
        final sync = PushTokenSyncService(
          messaging: messaging,
          registrar: registrar,
          authToken: () => authToken,
          platform: () => 'android',
          appVersion: () => '1.0.0',
        );
        await sync.syncAfterAuth();
        await sync.syncAfterAuth();
        expect(registrar.calls, hasLength(1));
        expect(registrar.calls.single.fcm, 'fcm-1');
        expect(registrar.calls.single.platform, 'android');
        expect(registrar.calls.single.version, '1.0.0');

        await sync.onTokenRefresh('fcm-2');
        expect(registrar.calls, hasLength(2));
        expect(registrar.calls.last.fcm, 'fcm-2');

        authToken = 'session-2';
        await sync.onTokenRefresh('fcm-2');
        expect(registrar.calls, hasLength(3));

        sync.reset();
        registrar.fail = true;
        await sync.onTokenRefresh('fcm-2');
        expect(registrar.calls, hasLength(4));
        // Failure is swallowed and retried on the next attempt.
        registrar.fail = false;
        await sync.onTokenRefresh('fcm-2');
        expect(registrar.calls, hasLength(5));

        authToken = null;
        await sync.syncAfterAuth();
        expect(registrar.calls, hasLength(5));
      },
    );
  });
}
