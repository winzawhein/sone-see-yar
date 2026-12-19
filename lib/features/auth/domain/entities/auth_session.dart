import 'current_user.dart';

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.tokenType,
    required this.expiresAfterInactiveDays,
    required this.user,
  });

  final String accessToken;
  final String tokenType;
  final int expiresAfterInactiveDays;
  final CurrentUser user;
}
