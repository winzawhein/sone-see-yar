import '../../../pages/domain/entities/static_page.dart';
import '../../domain/entities/auth_method.dart';

List<AuthMethod> enabledAuthMethods(AuthenticationConfig config) => [
  if (config.emailEnabled) AuthMethod.email,
  if (config.phoneEnabled) AuthMethod.phone,
];

AuthMethod effectiveAuthMethod(
  AuthenticationConfig config,
  AuthMethod preferred,
) {
  final available = enabledAuthMethods(config);
  if (available.contains(preferred)) return preferred;
  return available.isEmpty ? preferred : available.first;
}
