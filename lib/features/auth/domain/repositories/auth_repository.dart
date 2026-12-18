import '../entities/auth_session.dart';
import '../entities/login_input.dart';
import '../entities/otp_challenge.dart';
import '../entities/register_input.dart';
import '../entities/verification_token.dart';

abstract interface class AuthRepository {
  Future<OtpChallenge> sendRegistrationOtp(String phone);
  Future<VerificationToken> verifyRegistrationOtp({
    required String phone,
    required String code,
  });
  Future<AuthSession> register(RegisterInput input);
  Future<AuthSession> login(LoginInput input);
  Future<OtpChallenge> sendResetOtp(String phone);
  Future<VerificationToken> verifyResetOtp({
    required String phone,
    required String code,
  });
  Future<void> resetPassword({
    required String resetToken,
    required String password,
  });
  Future<void> logout();
  Future<void> logoutAll();
}
