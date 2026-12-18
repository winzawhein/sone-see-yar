import '../../domain/entities/credentials.dart';
import '../models/login_dto.dart';

import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> sendRegistrationOtp({Fields body = const {}}) => remote.send(
    ApiEndpoint.authSendRegistrationOtp,
    segments: [],
    body: body,
  );
  @override
  Future<Payload> verifyRegistrationOtp({Fields body = const {}}) => remote
      .send(ApiEndpoint.authVerifyRegistrationOtp, segments: [], body: body);
  @override
  Future<Payload> register({Fields body = const {}}) =>
      remote.send(ApiEndpoint.authRegister, segments: [], body: body);
  @override
  Future<String> login(Credentials input) async => LoginDto.token(
    await remote.send(ApiEndpoint.authLogin, body: LoginDto.request(input)),
  );
  @override
  Future<Payload> sendResetOtp({Fields body = const {}}) =>
      remote.send(ApiEndpoint.authSendResetOtp, segments: [], body: body);
  @override
  Future<Payload> verifyResetOtp({Fields body = const {}}) =>
      remote.send(ApiEndpoint.authVerifyResetOtp, segments: [], body: body);
  @override
  Future<Payload> resetPassword({Fields body = const {}}) =>
      remote.send(ApiEndpoint.authResetPassword, segments: [], body: body);
  @override
  Future<Payload> logout({Fields body = const {}}) =>
      remote.send(ApiEndpoint.authLogout, segments: [], body: body);
  @override
  Future<Payload> logoutAll({Fields body = const {}}) =>
      remote.send(ApiEndpoint.authLogoutAll, segments: [], body: body);
}
