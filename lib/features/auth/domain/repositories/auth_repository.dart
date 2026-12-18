import '../entities/credentials.dart';

import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class AuthRepository {
  Future<Payload> sendRegistrationOtp({Fields body = const {}});
  Future<Payload> verifyRegistrationOtp({Fields body = const {}});
  Future<Payload> register({Fields body = const {}});
  Future<String> login(Credentials input);
  Future<Payload> sendResetOtp({Fields body = const {}});
  Future<Payload> verifyResetOtp({Fields body = const {}});
  Future<Payload> resetPassword({Fields body = const {}});
  Future<Payload> logout({Fields body = const {}});
  Future<Payload> logoutAll({Fields body = const {}});
}
