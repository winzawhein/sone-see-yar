import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

import '../../domain/entities/auth_session.dart';
import '../../domain/entities/login_input.dart';
import '../../domain/entities/otp_challenge.dart';
import '../../domain/entities/register_input.dart';
import '../../domain/entities/verification_token.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/device_registrar.dart';
import '../models/auth_dtos.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this.remote);
  final RemoteSource remote;

  @override
  Future<OtpChallenge> sendRegistrationOtp(String phone) async =>
      AuthDtos.otpChallenge(
        await remote.send(
          ApiEndpoint.authSendRegistrationOtp,
          body: {'phone': phone},
        ),
      );

  @override
  Future<VerificationToken> verifyRegistrationOtp({
    required String phone,
    required String code,
  }) async => AuthDtos.verificationToken(
    await remote.send(
      ApiEndpoint.authVerifyRegistrationOtp,
      body: {'phone': phone, 'code': code},
    ),
    tokenKey: 'registration_token',
  );

  @override
  Future<AuthSession> register(RegisterInput input) async =>
      AuthDtos.authSession(
        await remote.send(
          ApiEndpoint.authRegister,
          body: AuthDtos.registerRequest(input),
        ),
      );

  @override
  Future<AuthSession> login(LoginInput input) async => AuthDtos.authSession(
    await remote.send(
      ApiEndpoint.authLogin,
      body: AuthDtos.loginRequest(input),
    ),
  );

  @override
  Future<OtpChallenge> sendResetOtp(String phone) async =>
      AuthDtos.otpChallenge(
        await remote.send(
          ApiEndpoint.authSendResetOtp,
          body: {'phone': phone},
        ),
      );

  @override
  Future<VerificationToken> verifyResetOtp({
    required String phone,
    required String code,
  }) async => AuthDtos.verificationToken(
    await remote.send(
      ApiEndpoint.authVerifyResetOtp,
      body: {'phone': phone, 'code': code},
    ),
    tokenKey: 'reset_token',
  );

  @override
  Future<void> resetPassword({
    required String resetToken,
    required String password,
  }) async {
    await remote.send(
      ApiEndpoint.authResetPassword,
      body: AuthDtos.resetPasswordRequest(
        resetToken: resetToken,
        password: password,
      ),
    );
  }

  @override
  Future<void> logout() async {
    await remote.send(ApiEndpoint.authLogout);
  }

  @override
  Future<void> logoutAll() async {
    await remote.send(ApiEndpoint.authLogoutAll);
  }
}

class ApiDeviceRegistrar implements DeviceRegistrar {
  const ApiDeviceRegistrar(this.remote);
  final RemoteSource remote;

  @override
  Future<void> registerPushDevice({
    required String fcmToken,
    required String platform,
    required String appVersion,
  }) async {
    final payload = await remote.send(
      ApiEndpoint.devicesRegister,
      body: AuthDtos.deviceRequest(
        fcmToken: fcmToken,
        platform: platform,
        appVersion: appVersion,
      ),
    );
    AuthDtos.device(payload);
  }
}

/// Exposed for contract tests that need the request builder directly.
Fields authShopExtrasBody(ShopExtrasInput input) =>
    AuthDtos.shopExtrasRequest(input);
