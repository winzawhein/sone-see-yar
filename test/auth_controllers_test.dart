import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/core/config/environment.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/core/storage/token_store.dart';
import 'package:sone_see_yar/features/auth/application/controllers/auth_controller.dart';
import 'package:sone_see_yar/features/auth/application/controllers/auth_flow_controller.dart';
import 'package:sone_see_yar/features/auth/application/controllers/current_user_controller.dart';
import 'package:sone_see_yar/features/auth/application/controllers/google_auth_controller.dart';
import 'package:sone_see_yar/features/auth/application/controllers/login_controller.dart';
import 'package:sone_see_yar/features/auth/application/controllers/otp_countdown_controller.dart';
import 'package:sone_see_yar/features/auth/application/providers/auth_providers.dart';
import 'package:sone_see_yar/features/auth/application/services/google_id_token_service.dart';
import 'package:sone_see_yar/features/auth/application/services/push_token_sync.dart';
import 'package:sone_see_yar/features/auth/domain/entities/auth_flow_state.dart';
import 'package:sone_see_yar/features/auth/domain/entities/auth_method.dart';
import 'package:sone_see_yar/features/auth/domain/entities/auth_session.dart';
import 'package:sone_see_yar/features/auth/domain/entities/current_user.dart';
import 'package:sone_see_yar/features/auth/domain/entities/login_input.dart';
import 'package:sone_see_yar/features/auth/domain/entities/otp_challenge.dart';
import 'package:sone_see_yar/features/auth/domain/entities/register_input.dart';
import 'package:sone_see_yar/features/auth/domain/entities/verification_token.dart';
import 'package:sone_see_yar/features/auth/domain/repositories/auth_repository.dart';
import 'package:sone_see_yar/features/profile/application/providers/profile_providers.dart';
import 'package:sone_see_yar/features/profile/domain/repositories/profile_repository.dart';
import 'package:sone_see_yar/features/shop/application/providers/shop_providers.dart';
import 'package:sone_see_yar/features/shop/domain/repositories/shop_repository.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

class FakeTokenStore implements TokenStore {
  FakeTokenStore([this.value]);
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> save(String? token) async {
    value = token;
  }
}

class FakeGoogleIdTokens implements GoogleIdTokenService {
  FakeGoogleIdTokens([this.token = 'firebase-id-token']);

  String? token;
  Object? error;
  int calls = 0;

  @override
  Future<String?> obtainFirebaseIdToken() async {
    calls++;
    if (error != null) throw error!;
    return token;
  }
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
  void reset() {
    resets++;
  }
}

class FakeAuthRepository implements AuthRepository {
  final calls = <String>[];
  final Map<String, List<Object>> errors = {};
  LoginInput? lastLogin;
  RegisterInput? lastRegister;
  String? lastRegistrationOtpPhone;
  String? lastRegistrationEmail;
  String? lastResetOtpPhone;
  String? lastResetEmail;
  String? lastVerifyCode;
  String? lastVerifiedEmail;
  String? lastResetToken;
  String? lastResetPassword;
  String? lastGoogleIdToken;
  bool logoutAllCalled = false;
  Completer<AuthSession>? loginCompleter;

  AuthSession session = const AuthSession(
    accessToken: 'token-1',
    tokenType: 'Bearer',
    expiresAfterInactiveDays: 90,
    user: CurrentUser(
      id: '01JD3K8Q2XAB12CD34EF56GH78',
      name: 'Ko Aung',
      phone: '+959791234567',
      accountType: 'individual',
      accountTypeLabel: 'Individual',
      locale: 'en',
      status: 'active',
      statusLabel: 'Active',
      isVerified: false,
      unreadNotifications: 0,
    ),
  );

  Future<void> _failIfAny(String key) async {
    final list = errors[key];
    if (list == null || list.isEmpty) return;
    final error = list.removeAt(0);
    if (error is AppFailure) throw error;
    throw error;
  }

  @override
  Future<OtpChallenge> sendRegistrationOtp(String phone) async {
    calls.add('sendRegistrationOtp');
    lastRegistrationOtpPhone = phone;
    await _failIfAny('sendRegistrationOtp');
    return const OtpChallenge(
      phone: '+959791234567',
      expiresIn: 300,
      resendAfter: 60,
    );
  }

  @override
  Future<VerificationToken> verifyRegistrationOtp({
    required String phone,
    required String code,
  }) async {
    calls.add('verifyRegistrationOtp');
    lastVerifyCode = code;
    await _failIfAny('verifyRegistrationOtp');
    return const VerificationToken(token: 'registration-token', expiresIn: 900);
  }

  @override
  Future<AuthSession> register(RegisterInput input) async {
    calls.add('register');
    lastRegister = input;
    await _failIfAny('register');
    return session;
  }

  @override
  Future<OtpChallenge> sendEmailRegistrationCode(String email) async {
    calls.add('sendEmailRegistrationCode');
    lastRegistrationEmail = email;
    await _failIfAny('sendEmailRegistrationCode');
    return const OtpChallenge(expiresIn: 600, resendAfter: 60);
  }

  @override
  Future<VerificationToken> verifyEmailRegistrationCode({
    required String email,
    required String code,
  }) async {
    calls.add('verifyEmailRegistrationCode');
    lastVerifiedEmail = email;
    lastVerifyCode = code;
    await _failIfAny('verifyEmailRegistrationCode');
    return const VerificationToken(
      token: 'email-registration-token',
      expiresIn: 900,
    );
  }

  @override
  Future<AuthSession> registerWithEmail(RegisterInput input) async {
    calls.add('registerWithEmail');
    lastRegister = input;
    await _failIfAny('registerWithEmail');
    return session;
  }

  @override
  Future<AuthSession> login(LoginInput input) async {
    calls.add('login');
    lastLogin = input;
    await _failIfAny('login');
    if (loginCompleter != null) return loginCompleter!.future;
    return session;
  }

  @override
  Future<AuthSession> loginWithGoogle({
    required String idToken,
    String? deviceName,
    String? platform,
    String? appVersion,
  }) async {
    calls.add('loginWithGoogle');
    lastGoogleIdToken = idToken;
    await _failIfAny('loginWithGoogle');
    return session;
  }

  @override
  Future<OtpChallenge> sendResetOtp(String phone) async {
    calls.add('sendResetOtp');
    lastResetOtpPhone = phone;
    await _failIfAny('sendResetOtp');
    return const OtpChallenge(
      phone: '+959791234567',
      expiresIn: 300,
      resendAfter: 60,
    );
  }

  @override
  Future<VerificationToken> verifyResetOtp({
    required String phone,
    required String code,
  }) async {
    calls.add('verifyResetOtp');
    lastVerifyCode = code;
    await _failIfAny('verifyResetOtp');
    return const VerificationToken(token: 'reset-token', expiresIn: 900);
  }

  @override
  Future<OtpChallenge> sendEmailResetCode(String email) async {
    calls.add('sendEmailResetCode');
    lastResetEmail = email;
    await _failIfAny('sendEmailResetCode');
    return const OtpChallenge(expiresIn: 600, resendAfter: 60);
  }

  @override
  Future<VerificationToken> verifyEmailResetCode({
    required String email,
    required String code,
  }) async {
    calls.add('verifyEmailResetCode');
    lastVerifiedEmail = email;
    lastVerifyCode = code;
    await _failIfAny('verifyEmailResetCode');
    return const VerificationToken(token: 'email-reset-token', expiresIn: 900);
  }

  @override
  Future<void> resetPassword({
    required String resetToken,
    required String password,
  }) async {
    calls.add('resetPassword');
    lastResetToken = resetToken;
    lastResetPassword = password;
    await _failIfAny('resetPassword');
  }

  @override
  Future<void> resetEmailPassword({
    required String resetToken,
    required String password,
  }) async {
    calls.add('resetEmailPassword');
    lastResetToken = resetToken;
    lastResetPassword = password;
    await _failIfAny('resetEmailPassword');
  }

  @override
  Future<void> logout() async {
    calls.add('logout');
    await _failIfAny('logout');
  }

  @override
  Future<void> logoutAll() async {
    calls.add('logoutAll');
    logoutAllCalled = true;
    await _failIfAny('logoutAll');
  }
}

class FakeShopRepository implements ShopRepository {
  Object? updateError;
  Fields? lastUpdateBody;
  @override
  Future<Payload> update({Fields body = const {}}) async {
    lastUpdateBody = body;
    if (updateError != null) throw updateError!;
    return const Payload(null);
  }

  @override
  Future<Payload> details(String id, {Fields query = const {}}) async =>
      const Payload(null);
  @override
  Future<Payload> listings(String shop, {Fields query = const {}}) async =>
      const Payload(null);
  @override
  Future<Payload> mine({Fields query = const {}}) async => const Payload(null);
  @override
  Future<Payload> uploadLogo({
    Fields body = const {},
    required Map<String, Upload> files,
  }) async => const Payload(null);
  @override
  Future<Payload> uploadCover({
    Fields body = const {},
    required Map<String, Upload> files,
  }) async => const Payload(null);
}

Map<String, dynamic> userPayloadJson() => {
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
};

class FakeProfileRepository implements ProfileRepository {
  @override
  Future<Payload> linkGoogle(String firebaseIdToken) =>
      throw UnimplementedError();
  Object? meError;
  Object meData = userPayloadJson();
  @override
  Future<Payload> me({Fields query = const {}}) async {
    if (meError != null) throw meError!;
    return Payload(meData);
  }

  @override
  Future<Payload> changePassword({Fields body = const {}}) async =>
      const Payload(null);
  @override
  Future<Payload> deleteAccount({Fields body = const {}}) async =>
      const Payload(null);
  @override
  Future<Payload> sendPhoneOtp({Fields body = const {}}) async =>
      const Payload(null);
  @override
  Future<Payload> update({Fields body = const {}}) async => const Payload(null);
  @override
  Future<Payload> uploadAvatar({
    Fields body = const {},
    required Map<String, Upload> files,
  }) async => const Payload(null);
  @override
  Future<Payload> verifyPhone({Fields body = const {}}) async =>
      const Payload(null);
}

({
  ProviderContainer container,
  FakeTokenStore store,
  FakeAuthRepository repo,
  FakePushSync push,
  FakeProfileRepository profile,
  FakeShopRepository shop,
  FakeGoogleIdTokens google,
})
make({
  String? token,
  FakeAuthRepository? repo,
  FakeProfileRepository? profile,
  FakeGoogleIdTokens? google,
}) {
  final store = FakeTokenStore(token);
  final authRepo = repo ?? FakeAuthRepository();
  final push = FakePushSync();
  final profileRepo = profile ?? FakeProfileRepository();
  final shopRepo = FakeShopRepository();
  final googleTokens = google ?? FakeGoogleIdTokens();
  final container = ProviderContainer(
    overrides: [
      tokenStoreProvider.overrideWithValue(store),
      authRepositoryProvider.overrideWithValue(authRepo),
      googleIdTokenProvider.overrideWithValue(googleTokens),
      profileRepositoryProvider.overrideWithValue(profileRepo),
      shopRepositoryProvider.overrideWithValue(shopRepo),
      pushTokenSyncProvider.overrideWithValue(push),
    ],
  );
  addTearDown(container.dispose);
  return (
    container: container,
    store: store,
    repo: authRepo,
    push: push,
    profile: profileRepo,
    shop: shopRepo,
    google: googleTokens,
  );
}

Future<void> settle() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

Future<void> reachDetails(
  ProviderContainer container,
  FakeAuthRepository repo,
  AuthFlowController flow,
) async {
  flow.startRegister();
  await flow.sendOtp(phoneInput: '09791234567');
  await flow.verifyOtp('123456');
  expect(
    container.read(authFlowControllerProvider).registerStep,
    RegisterStep.details,
  );
}

void main() {
  group('Login', () {
    test(
      'success normalizes phone, saves token, sets user and syncs push',
      () async {
        final env = make();
        final sub = env.container.listen(loginControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final login = env.container.read(loginControllerProvider.notifier);
        final ok = await login.submit(
          phoneInput: '09 791 234 567',
          password: 'secret-pass',
        );
        expect(ok, isTrue);
        expect(env.repo.lastLogin!.phone, '+959791234567');
        expect(
          env.repo.lastLogin!.deviceName,
          'Sone See Yar ${Environment.apiPlatform}',
        );
        expect(env.repo.lastLogin!.platform, Environment.apiPlatform);
        expect(env.repo.lastLogin!.appVersion, Environment.version);
        expect(env.store.value, 'token-1');
        expect(
          env.container.read(sessionProvider).status,
          SessionStatus.authenticated,
        );
        expect(env.container.read(currentUserProvider).value?.name, 'Ko Aung');
        expect(env.push.syncs, greaterThanOrEqualTo(1));
        expect(env.container.read(loginControllerProvider).failure, isNull);
        expect(env.container.read(loginControllerProvider).submitting, isFalse);
      },
    );

    test('guards double submit', () async {
      final repo = FakeAuthRepository()
        ..loginCompleter = Completer<AuthSession>();
      final env = make(repo: repo);
      final sub = env.container.listen(loginControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final login = env.container.read(loginControllerProvider.notifier);
      final first = login.submit(
        phoneInput: '09791234567',
        password: 'secret-pass',
      );
      await settle();
      expect(env.container.read(loginControllerProvider).submitting, isTrue);
      final second = await login.submit(
        phoneInput: '09791234567',
        password: 'secret-pass',
      );
      expect(second, isFalse);
      expect(repo.calls.where((c) => c == 'login'), hasLength(1));
      repo.loginCompleter!.complete(repo.session);
      expect(await first, isTrue);
    });

    test('invalid credentials shows form error and stores no token', () async {
      final repo = FakeAuthRepository();
      repo.errors['login'] = [
        const AppFailure(
          FailureKind.unauthorized,
          status: 401,
          code: 'INVALID_CREDENTIALS',
          message: 'The phone number or password is incorrect.',
        ),
      ];
      final env = make(repo: repo);
      final sub = env.container.listen(loginControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final ok = await env.container
          .read(loginControllerProvider.notifier)
          .submit(phoneInput: '09791234567', password: 'wrong');
      expect(ok, isFalse);
      final state = env.container.read(loginControllerProvider);
      expect(state.failure?.code, 'INVALID_CREDENTIALS');
      expect(
        state.failure?.message,
        'The phone number or password is incorrect.',
      );
      expect(state.fieldErrors, isEmpty);
      expect(state.submitting, isFalse);
      expect(env.store.value, isNull);
      expect(
        env.container.read(sessionProvider).status,
        isNot(SessionStatus.authenticated),
      );
    });

    test('suspended clears password and keeps session guest', () async {
      final repo = FakeAuthRepository();
      repo.errors['login'] = [
        const AppFailure(
          FailureKind.forbidden,
          status: 403,
          code: 'ACCOUNT_SUSPENDED',
          message: 'Your account has been suspended. Please contact support.',
        ),
      ];
      final env = make(repo: repo);
      final sub = env.container.listen(loginControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final ok = await env.container
          .read(loginControllerProvider.notifier)
          .submit(phoneInput: '09791234567', password: 'secret');
      expect(ok, isFalse);
      final state = env.container.read(loginControllerProvider);
      expect(state.failure?.code, 'ACCOUNT_SUSPENDED');
      expect(state.clearPasswordCounter, 1);
      expect(env.store.value, isNull);
    });

    test('rate limit exposes retry_after lockout and blocks submit', () async {
      final repo = FakeAuthRepository();
      repo.errors['login'] = [
        const AppFailure(
          FailureKind.rateLimited,
          status: 429,
          code: 'RATE_LIMITED',
          message: 'Too many attempts.',
          details: {'retry_after': 30},
        ),
      ];
      final env = make(repo: repo);
      final sub = env.container.listen(loginControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final login = env.container.read(loginControllerProvider.notifier);
      final ok = await login.submit(
        phoneInput: '09791234567',
        password: 'secret',
      );
      expect(ok, isFalse);
      expect(env.container.read(loginControllerProvider).lockoutRemaining, 30);
      expect(env.container.read(loginControllerProvider).locked, isTrue);
      final second = await login.submit(
        phoneInput: '09791234567',
        password: 'secret',
      );
      expect(second, isFalse);
      expect(repo.calls.where((c) => c == 'login'), hasLength(1));
    });

    test('local validation maps field errors without a request', () async {
      final env = make();
      final sub = env.container.listen(loginControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final ok = await env.container
          .read(loginControllerProvider.notifier)
          .submit(phoneInput: '', password: '');
      expect(ok, isFalse);
      expect(env.repo.calls, isEmpty);
      final state = env.container.read(loginControllerProvider);
      expect(state.fieldErrors['phone'], isNotEmpty);
      expect(state.fieldErrors['password'], isNotEmpty);
    });

    test('offline failure keeps session guest and no token', () async {
      final repo = FakeAuthRepository();
      repo.errors['login'] = [const AppFailure(FailureKind.offline)];
      final env = make(repo: repo);
      final sub = env.container.listen(loginControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final ok = await env.container
          .read(loginControllerProvider.notifier)
          .submit(phoneInput: '09791234567', password: 'secret');
      expect(ok, isFalse);
      expect(
        env.container.read(loginControllerProvider).failure?.kind,
        FailureKind.offline,
      );
      expect(env.store.value, isNull);
    });

    test('logout clears local session even when remote fails', () async {
      final repo = FakeAuthRepository();
      repo.errors['logout'] = [const AppFailure(FailureKind.offline)];
      final env = make(repo: repo);
      final sub = env.container.listen(authControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final auth = env.container.read(authControllerProvider.notifier);
      await auth.login(
        const LoginInput(
          phone: '09791234567',
          password: 'secret',
          deviceName: 'Sone See Yar android',
          platform: 'android',
          appVersion: '1.0.0',
        ),
      );
      expect(env.store.value, 'token-1');
      await auth.logout();
      expect(env.store.value, isNull);
      expect(env.container.read(sessionProvider).status, SessionStatus.guest);
      expect(env.container.read(currentUserProvider).value, isNull);
      expect(env.container.read(authRedirectProvider)?.reason, 'logged_out');
      expect(env.push.resets, greaterThanOrEqualTo(1));

      await auth.logoutAll();
      expect(repo.logoutAllCalled, isTrue);
    });
  });

  group('Registration flow', () {
    test(
      'guards step skip, validates phone, sends OTP, cooldown, verify, details',
      () async {
        final env = make();
        final sub = env.container.listen(authFlowControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final flow = env.container.read(authFlowControllerProvider.notifier);
        flow.startRegister();

        expect(
          await flow.submitRegistration(
            name: 'Ko Aung',
            password: 'secret-pass',
            passwordConfirmation: 'secret-pass',
          ),
          isNull,
        );
        expect(env.repo.calls, isEmpty);
        expect(
          env.container.read(authFlowControllerProvider).failure?.code,
          'TOKEN_INVALID',
        );

        flow.startRegister();
        await flow.sendOtp(phoneInput: '123');
        expect(env.repo.calls, isEmpty);
        expect(
          env.container.read(authFlowControllerProvider).fieldErrors['phone'],
          isNotEmpty,
        );

        await flow.sendOtp(phoneInput: '09791234567');
        expect(env.repo.lastRegistrationOtpPhone, '+959791234567');
        var state = env.container.read(authFlowControllerProvider);
        expect(state.registerStep, RegisterStep.otp);
        expect(state.fieldErrors, isEmpty);
        var countdown = env.container.read(otpCountdownProvider);
        expect(countdown.resendRemaining, 60);
        expect(countdown.expiresRemaining, 300);

        await flow.resendOtp();
        expect(
          env.repo.calls.where((c) => c == 'sendRegistrationOtp'),
          hasLength(1),
        );
        env.container.read(otpCountdownProvider.notifier).stop();
        await flow.resendOtp();
        expect(
          env.repo.calls.where((c) => c == 'sendRegistrationOtp'),
          hasLength(2),
        );
        state = env.container.read(authFlowControllerProvider);
        expect(state.notice, 'A verification code has been sent.');

        await flow.verifyOtp('12');
        state = env.container.read(authFlowControllerProvider);
        expect(state.fieldErrors['code'], isNotEmpty);
        expect(
          env.repo.calls.where((c) => c == 'verifyRegistrationOtp'),
          isEmpty,
        );

        env.repo.errors['verifyRegistrationOtp'] = [
          const AppFailure(
            FailureKind.validation,
            status: 422,
            code: 'OTP_INVALID',
            message: 'The verification code is incorrect.',
            details: {'attempts_remaining': 4},
          ),
          const AppFailure(
            FailureKind.rateLimited,
            status: 429,
            code: 'OTP_TOO_MANY_ATTEMPTS',
            message: 'Too many incorrect attempts. Please request a new code.',
          ),
        ];
        await flow.verifyOtp('123456');
        state = env.container.read(authFlowControllerProvider);
        expect(state.failure?.code, 'OTP_INVALID');
        expect(state.attemptsRemaining, 4);
        expect(
          state.fieldErrors['code']!.first,
          contains('4 attempts remaining'),
        );

        await flow.verifyOtp('123456');
        state = env.container.read(authFlowControllerProvider);
        expect(state.otpBlocked, isTrue);
        expect(state.failure?.code, 'OTP_TOO_MANY_ATTEMPTS');
        final verifyCalls = env.repo.calls
            .where((c) => c == 'verifyRegistrationOtp')
            .length;
        await flow.verifyOtp('123456');
        expect(
          env.repo.calls.where((c) => c == 'verifyRegistrationOtp').length,
          verifyCalls,
        );

        env.container.read(otpCountdownProvider.notifier).stop();
        await flow.resendOtp();
        state = env.container.read(authFlowControllerProvider);
        expect(state.otpBlocked, isFalse);
        expect(state.notice, 'A verification code has been sent.');

        await flow.verifyOtp('123456');
        state = env.container.read(authFlowControllerProvider);
        expect(state.registerStep, RegisterStep.details);
        expect(state.registrationToken, 'registration-token');
        expect(state.tokenExpiresAt, isNotNull);

        flow.changePhone();
        state = env.container.read(authFlowControllerProvider);
        expect(state.registerStep, RegisterStep.phone);
        expect(state.registrationToken, isNull);
        expect(state.normalizedPhone, isNull);
        expect(state.phoneInput, '09791234567');
        expect(env.container.read(otpCountdownProvider).resendRemaining, 0);
      },
    );

    test('individual registration succeeds without shop follow-up', () async {
      final env = make();
      final sub = env.container.listen(authFlowControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final flow = env.container.read(authFlowControllerProvider.notifier);
      await reachDetails(env.container, env.repo, flow);

      final outcome = await flow.submitRegistration(
        name: ' Ko Aung ',
        password: 'secret-pass',
        passwordConfirmation: 'secret-pass',
        openingHours: 'ignored',
        description: 'ignored',
      );
      expect(outcome, isNotNull);
      expect(outcome!.notice, isNull);
      final input = env.repo.lastRegister!;
      expect(input.name, 'Ko Aung');
      expect(input.accountType, AccountTypes.individual);
      expect(input.address, isNull);
      expect(input.township, isNull);
      expect(input.openingHours, isNull);
      expect(input.description, isNull);
      expect(input.locale, 'en');
      expect(input.platform, Environment.apiPlatform);
      expect(input.appVersion, Environment.version);
      expect(env.shop.lastUpdateBody, isNull);
      expect(env.store.value, 'token-1');
      expect(
        env.container.read(sessionProvider).status,
        SessionStatus.authenticated,
      );
      expect(env.container.read(currentUserProvider).value?.name, 'Ko Aung');
      expect(env.push.syncs, greaterThanOrEqualTo(1));
      await settle();
      expect(env.container.read(authTransitionHoldProvider), isFalse);
    });

    test(
      'business registration sends allowed fields and follows up shop extras',
      () async {
        final env = make();
        final sub = env.container.listen(authFlowControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final flow = env.container.read(authFlowControllerProvider.notifier);
        await reachDetails(env.container, env.repo, flow);

        final outcome = await flow.submitRegistration(
          name: 'Golden Mobile Shop',
          password: 'secret-pass',
          passwordConfirmation: 'secret-pass',
          accountType: AccountTypes.business,
          address: 'No. 12, Yangon',
          township: 'chanayethazan',
          openingHours: 'Mon–Sat 9:00–18:00',
          description: 'New and used phones.',
        );
        expect(outcome, isNotNull);
        expect(outcome!.notice, isNull);
        final input = env.repo.lastRegister!;
        expect(input.accountType, AccountTypes.business);
        expect(input.address, 'No. 12, Yangon');
        expect(input.township, 'chanayethazan');
        final shopBody = env.shop.lastUpdateBody!;
        expect(shopBody['name'], 'Golden Mobile Shop');
        expect(shopBody['address'], 'No. 12, Yangon');
        expect(shopBody['township'], 'chanayethazan');
        expect(shopBody['phones'], ['+959791234567']);
        expect(shopBody['description'], {'en': 'New and used phones.'});
        expect(shopBody['opening_hours'], 'Mon–Sat 9:00–18:00');
        await settle();
      },
    );

    test(
      'business follow-up failure keeps registration and sets notice',
      () async {
        final env = make();
        env.shop.updateError = const AppFailure(FailureKind.offline);
        final sub = env.container.listen(authFlowControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final flow = env.container.read(authFlowControllerProvider.notifier);
        await reachDetails(env.container, env.repo, flow);

        final outcome = await flow.submitRegistration(
          name: 'Golden Mobile Shop',
          password: 'secret-pass',
          passwordConfirmation: 'secret-pass',
          accountType: AccountTypes.business,
          address: 'No. 12, Yangon',
          openingHours: 'Mon–Sat',
        );
        expect(outcome, isNotNull);
        expect(
          outcome!.notice,
          'Your account was created. Add your shop details in Shop settings.',
        );
        expect(env.store.value, 'token-1');
        expect(
          env.container.read(sessionProvider).status,
          SessionStatus.authenticated,
        );
        expect(
          env.container.read(authFlowControllerProvider).notice,
          outcome.notice,
        );
        await settle();
      },
    );

    test('business validation and server field mapping', () async {
      final env = make();
      final sub = env.container.listen(authFlowControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final flow = env.container.read(authFlowControllerProvider.notifier);
      await reachDetails(env.container, env.repo, flow);

      expect(
        await flow.submitRegistration(
          name: 'A',
          password: 'short',
          passwordConfirmation: 'other',
          accountType: AccountTypes.business,
          address: '',
        ),
        isNull,
      );
      var state = env.container.read(authFlowControllerProvider);
      expect(state.fieldErrors['name'], isNotEmpty);
      expect(state.fieldErrors['password'], isNotEmpty);
      expect(state.fieldErrors['password_confirmation'], isNotEmpty);
      expect(state.fieldErrors['address'], isNotEmpty);
      expect(env.repo.calls.where((c) => c == 'register'), isEmpty);

      env.repo.errors['register'] = [
        const AppFailure(
          FailureKind.validation,
          status: 422,
          code: 'VALIDATION_ERROR',
          message: 'The given data was invalid.',
          details: {
            'shop.name': ['Shop name taken.'],
          },
        ),
      ];
      final outcome = await flow.submitRegistration(
        name: 'Shop',
        password: 'secret-pass',
        passwordConfirmation: 'secret-pass',
        accountType: AccountTypes.business,
        address: 'No. 12',
      );
      expect(outcome, isNull);
      state = env.container.read(authFlowControllerProvider);
      expect(state.fieldErrors['name'], ['Shop name taken.']);
    });

    test(
      'TOKEN_INVALID clears token and startAgain keeps phone and draft',
      () async {
        final repo = FakeAuthRepository();
        repo.errors['register'] = [
          const AppFailure(
            FailureKind.validation,
            status: 422,
            code: 'TOKEN_INVALID',
            message: 'This link or token is invalid.',
          ),
        ];
        final env = make(repo: repo);
        final sub = env.container.listen(authFlowControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final flow = env.container.read(authFlowControllerProvider.notifier);
        await reachDetails(env.container, env.repo, flow);
        flow.setDraftName('Saved Draft');
        final outcome = await flow.submitRegistration(
          name: 'Saved Draft',
          password: 'secret-pass',
          passwordConfirmation: 'secret-pass',
        );
        expect(outcome, isNull);
        var state = env.container.read(authFlowControllerProvider);
        expect(state.failure?.code, 'TOKEN_INVALID');
        expect(state.registrationToken, isNull);
        expect(state.tokenExpiresAt, isNull);

        flow.startAgain();
        state = env.container.read(authFlowControllerProvider);
        expect(state.registerStep, RegisterStep.phone);
        expect(state.phoneInput, '09791234567');
        expect(state.draft.name, 'Saved Draft');
        expect(state.registrationToken, isNull);
        expect(state.failure, isNull);
        expect(state.formResetCounter, greaterThan(1));
      },
    );
  });

  group('Password reset flow', () {
    test(
      'anti-enumeration advances, reaches done and clears secrets',
      () async {
        final env = make();
        final sub = env.container.listen(authFlowControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final flow = env.container.read(authFlowControllerProvider.notifier);
        flow.startReset();

        expect(
          await flow.submitResetPassword(
            password: 'new-secret-pass',
            passwordConfirmation: 'new-secret-pass',
          ),
          isFalse,
        );
        expect(
          env.container.read(authFlowControllerProvider).failure?.code,
          'TOKEN_INVALID',
        );
        expect(env.repo.calls, isEmpty);

        flow.startReset();
        await flow.sendOtp(phoneInput: '+959791234567');
        expect(env.repo.lastResetOtpPhone, '+959791234567');
        expect(
          env.container.read(authFlowControllerProvider).resetStep,
          ResetStep.otp,
        );
        await flow.verifyOtp('123456');
        var state = env.container.read(authFlowControllerProvider);
        expect(state.resetStep, ResetStep.newPassword);
        expect(state.resetToken, 'reset-token');

        expect(
          await flow.submitResetPassword(
            password: 'short',
            passwordConfirmation: 'different',
          ),
          isFalse,
        );
        state = env.container.read(authFlowControllerProvider);
        expect(state.fieldErrors['password'], isNotEmpty);
        expect(state.fieldErrors['password_confirmation'], isNotEmpty);
        expect(env.repo.calls.where((c) => c == 'resetPassword'), isEmpty);

        expect(
          await flow.submitResetPassword(
            password: 'new-secret-pass',
            passwordConfirmation: 'new-secret-pass',
          ),
          isTrue,
        );
        state = env.container.read(authFlowControllerProvider);
        expect(state.resetStep, ResetStep.done);
        expect(state.resetToken, isNull);
        expect(state.failure, isNull);
        expect(env.repo.lastResetToken, 'reset-token');
        expect(env.repo.lastResetPassword, 'new-secret-pass');
      },
    );

    test(
      'TOKEN_INVALID on reset clears token and startAgain returns to phone',
      () async {
        final repo = FakeAuthRepository();
        final env = make(repo: repo);
        final sub = env.container.listen(authFlowControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final flow = env.container.read(authFlowControllerProvider.notifier);
        flow.startReset();
        await flow.sendOtp(phoneInput: '09791234567');
        await flow.verifyOtp('123456');
        repo.errors['resetPassword'] = [
          const AppFailure(
            FailureKind.validation,
            status: 422,
            code: 'TOKEN_INVALID',
            message: 'This link or token is invalid.',
          ),
        ];
        final ok = await flow.submitResetPassword(
          password: 'new-secret-pass',
          passwordConfirmation: 'new-secret-pass',
        );
        expect(ok, isFalse);
        var state = env.container.read(authFlowControllerProvider);
        expect(state.failure?.code, 'TOKEN_INVALID');
        expect(state.resetToken, isNull);
        flow.startAgain();
        state = env.container.read(authFlowControllerProvider);
        expect(state.resetStep, ResetStep.phone);
        expect(state.phoneInput, '09791234567');
        expect(state.failure, isNull);
      },
    );
  });

  group('Email and Google authentication', () {
    test('email login normalizes the address and never sends phone', () async {
      final env = make();
      final sub = env.container.listen(loginControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final ok = await env.container
          .read(loginControllerProvider.notifier)
          .submit(emailInput: ' Aung@Example.com ', password: 'secret-pass');
      expect(ok, isTrue);
      expect(env.repo.lastLogin!.email, 'aung@example.com');
      expect(env.repo.lastLogin!.phone, isNull);
      expect(env.store.value, 'token-1');
      expect(
        env.container.read(sessionProvider).status,
        SessionStatus.authenticated,
      );
    });

    test('email login validates email and supports switching method', () async {
      final env = make();
      final sub = env.container.listen(loginControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final controller = env.container.read(loginControllerProvider.notifier);
      final ok = await controller.submit(
        emailInput: 'not-an-email',
        password: '',
      );
      expect(ok, isFalse);
      expect(env.repo.calls, isEmpty);
      var state = env.container.read(loginControllerProvider);
      expect(state.fieldErrors['email'], isNotEmpty);
      expect(state.fieldErrors['password'], isNotEmpty);
      controller.chooseMethod(AuthMethod.phone);
      state = env.container.read(loginControllerProvider);
      expect(state.method, AuthMethod.phone);
      expect(state.fieldErrors, isEmpty);
      expect(state.failure, isNull);
    });

    test(
      'email registration uses email endpoints and omits empty shop phone',
      () async {
        final env = make();
        env.repo.session = const AuthSession(
          accessToken: 'token-1',
          tokenType: 'Bearer',
          expiresAfterInactiveDays: 90,
          user: CurrentUser(
            id: '01JD3K8Q2XAB12CD34EF56GH78',
            name: 'Golden Shop',
            phone: '',
            email: 'aung@example.com',
            accountType: 'business',
            accountTypeLabel: 'Business',
            locale: 'en',
            status: 'active',
            statusLabel: 'Active',
            isVerified: false,
            unreadNotifications: 0,
          ),
        );
        final sub = env.container.listen(authFlowControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final flow = env.container.read(authFlowControllerProvider.notifier);
        flow.startRegister(method: AuthMethod.email);

        await flow.sendOtp(emailInput: ' Aung@Example.com ');
        expect(env.repo.lastRegistrationEmail, 'aung@example.com');
        var state = env.container.read(authFlowControllerProvider);
        expect(state.method, AuthMethod.email);
        expect(state.normalizedEmail, 'aung@example.com');
        expect(state.normalizedPhone, isNull);
        expect(state.registerStep, RegisterStep.otp);
        var countdown = env.container.read(otpCountdownProvider);
        expect(countdown.resendRemaining, 60);
        expect(countdown.expiresRemaining, 600);

        await flow.verifyOtp('123456');
        expect(env.repo.lastVerifiedEmail, 'aung@example.com');
        state = env.container.read(authFlowControllerProvider);
        expect(state.registerStep, RegisterStep.details);
        expect(state.registrationToken, 'email-registration-token');

        final outcome = await flow.submitRegistration(
          name: 'Golden Shop',
          password: 'secret-pass',
          passwordConfirmation: 'secret-pass',
          accountType: AccountTypes.business,
          address: 'No. 12, Yangon',
          openingHours: 'Mon–Sat',
        );
        expect(outcome, isNotNull);
        expect(env.repo.calls, contains('registerWithEmail'));
        expect(env.repo.calls, isNot(contains('register')));
        final input = env.repo.lastRegister!;
        expect(input.address, 'No. 12, Yangon');
        expect(input.accountType, AccountTypes.business);
        final shopBody = env.shop.lastUpdateBody!;
        expect(shopBody.containsKey('phones'), isFalse);
        expect(shopBody['opening_hours'], 'Mon–Sat');
        await settle();
        expect(env.container.read(authTransitionHoldProvider), isFalse);
      },
    );

    test(
      'email registration validates the email before sending a code',
      () async {
        final env = make();
        final sub = env.container.listen(authFlowControllerProvider, (_, _) {});
        addTearDown(sub.close);
        final flow = env.container.read(authFlowControllerProvider.notifier);
        flow.startRegister(method: AuthMethod.email);
        await flow.sendOtp(emailInput: 'bad');
        expect(env.repo.calls, isEmpty);
        final state = env.container.read(authFlowControllerProvider);
        expect(state.fieldErrors['email'], isNotEmpty);
        expect(state.registerStep, RegisterStep.identifier);
      },
    );

    test('email password reset uses the email reset endpoints', () async {
      final env = make();
      final sub = env.container.listen(authFlowControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final flow = env.container.read(authFlowControllerProvider.notifier);
      flow.startReset(method: AuthMethod.email);

      await flow.sendOtp(emailInput: 'Aung@Example.com');
      expect(env.repo.lastResetEmail, 'aung@example.com');
      expect(
        env.container.read(authFlowControllerProvider).resetStep,
        ResetStep.otp,
      );
      await flow.verifyOtp('123456');
      var state = env.container.read(authFlowControllerProvider);
      expect(state.resetStep, ResetStep.newPassword);
      expect(state.resetToken, 'email-reset-token');
      expect(state.normalizedEmail, 'aung@example.com');

      final ok = await flow.submitResetPassword(
        password: 'new-secret-pass',
        passwordConfirmation: 'new-secret-pass',
      );
      expect(ok, isTrue);
      expect(env.repo.calls, contains('resetEmailPassword'));
      expect(env.repo.calls, isNot(contains('resetPassword')));
      expect(env.repo.lastResetToken, 'email-reset-token');
      expect(env.repo.lastResetPassword, 'new-secret-pass');
      state = env.container.read(authFlowControllerProvider);
      expect(state.resetStep, ResetStep.done);
    });

    test(
      'Google sign-in sends the Firebase ID token and establishes session',
      () async {
        final google = FakeGoogleIdTokens('firebase-id-token');
        final env = make(google: google);
        final sub = env.container.listen(
          googleAuthControllerProvider,
          (_, _) {},
        );
        addTearDown(sub.close);
        final ok = await env.container
            .read(googleAuthControllerProvider.notifier)
            .signIn();
        expect(ok, isTrue);
        expect(google.calls, 1);
        expect(env.repo.lastGoogleIdToken, 'firebase-id-token');
        expect(
          env.container.read(googleAuthControllerProvider).submitting,
          isFalse,
        );
        expect(
          env.container.read(googleAuthControllerProvider).failure,
          isNull,
        );
        expect(env.store.value, 'token-1');
        expect(
          env.container.read(sessionProvider).status,
          SessionStatus.authenticated,
        );
      },
    );

    test('Google cancellation and failures do not authenticate', () async {
      final google = FakeGoogleIdTokens(null);
      final env = make(google: google);
      final sub = env.container.listen(googleAuthControllerProvider, (_, _) {});
      addTearDown(sub.close);
      final controller = env.container.read(
        googleAuthControllerProvider.notifier,
      );
      expect(await controller.signIn(), isFalse);
      expect(env.repo.calls, isEmpty);
      expect(env.container.read(googleAuthControllerProvider).failure, isNull);
      expect(env.store.value, isNull);

      google.token = 'firebase-id-token';
      google.error = const AppFailure(
        FailureKind.forbidden,
        code: 'GOOGLE_SIGN_IN_FAILED',
      );
      expect(await controller.signIn(), isFalse);
      expect(env.repo.calls, isEmpty);
      expect(
        env.container.read(googleAuthControllerProvider).failure?.code,
        'GOOGLE_SIGN_IN_FAILED',
      );

      google.error = null;
      env.repo.errors['loginWithGoogle'] = [
        const AppFailure(
          FailureKind.conflict,
          status: 409,
          code: 'ACCOUNT_LINK_REQUIRED',
          message: 'Link Google from Settings.',
        ),
      ];
      expect(await controller.signIn(), isFalse);
      final state = env.container.read(googleAuthControllerProvider);
      expect(state.failure?.code, 'ACCOUNT_LINK_REQUIRED');
      expect(state.submitting, isFalse);
      expect(env.store.value, isNull);
      expect(
        env.container.read(sessionProvider).status,
        isNot(SessionStatus.authenticated),
      );
    });
  });

  group('Session and current user', () {
    test('restore without token is guest', () async {
      final env = make();
      await env.container.read(sessionProvider.notifier).restore();
      expect(env.container.read(sessionProvider).status, SessionStatus.guest);
      expect(env.container.read(sessionProvider).token, isNull);
      expect(env.profile.meError, isNull);
    });

    test('restore with token is optimistic and refreshes /me', () async {
      final env = make(token: 'saved-token');
      await env.container.read(sessionProvider.notifier).restore();
      expect(
        env.container.read(sessionProvider).status,
        SessionStatus.authenticated,
      );
      expect(env.container.read(sessionProvider).token, 'saved-token');
      await settle();
      expect(
        env.container.read(currentUserProvider).value?.phone,
        '+959791234567',
      );
      expect(env.push.syncs, greaterThanOrEqualTo(1));
    });

    test('offline /me keeps authenticated session', () async {
      final profile = FakeProfileRepository()
        ..meError = const AppFailure(FailureKind.offline);
      final env = make(token: 'saved-token', profile: profile);
      await env.container.read(sessionProvider.notifier).restore();
      await settle();
      expect(
        env.container.read(sessionProvider).status,
        SessionStatus.authenticated,
      );
      expect(env.store.value, 'saved-token');
      expect(env.container.read(currentUserProvider).hasError, isTrue);
    });

    test('expire clears session once and stores redirect/notice', () async {
      final env = make(token: 'saved-token');
      await env.container.read(sessionProvider.notifier).restore();
      await settle();
      final session = env.container.read(sessionProvider.notifier);
      await session.expire(reason: 'session_expired', next: '/favorites');
      var state = env.container.read(sessionProvider);
      expect(state.status, SessionStatus.guest);
      expect(env.store.value, isNull);
      expect(env.container.read(currentUserProvider).value, isNull);
      expect(
        env.container.read(authRedirectProvider)?.reason,
        'session_expired',
      );
      expect(env.container.read(authRedirectProvider)?.next, '/favorites');

      await session.expire(reason: 'suspended', message: 'Suspended');
      expect(
        env.container.read(authRedirectProvider)?.reason,
        'session_expired',
      );
      expect(env.container.read(authNoticeProvider), isNull);

      await session.expire(
        reason: 'suspended',
        message: 'Your account has been suspended.',
        force: true,
      );
      expect(env.container.read(authRedirectProvider)?.reason, 'suspended');
      expect(
        env.container.read(authNoticeProvider)?.message,
        'Your account has been suspended.',
      );
      expect(env.container.read(authNoticeProvider)?.isError, isTrue);
    });
  });
}
