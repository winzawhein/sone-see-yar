import '../../domain/repositories/device_registrar.dart';

/// App-side messaging hand-off. Firebase packages are not approved yet, so the
/// default implementation is a no-op until FCM is wired behind this interface.
abstract interface class PushMessaging {
  Future<String?> requestToken();
}

class NoopPushMessaging implements PushMessaging {
  const NoopPushMessaging();
  @override
  Future<String?> requestToken() async => null;
}

abstract interface class PushTokenSync {
  Future<void> syncAfterAuth();
  Future<void> onTokenRefresh(String token);
  void reset();
}

class NoopPushTokenSync implements PushTokenSync {
  const NoopPushTokenSync();
  @override
  Future<void> syncAfterAuth() async {}
  @override
  Future<void> onTokenRefresh(String token) async {}
  @override
  void reset() {}
}

class PushTokenSyncService implements PushTokenSync {
  PushTokenSyncService({
    required this.messaging,
    required this.registrar,
    required this.authToken,
    required this.platform,
    required this.appVersion,
  });

  final PushMessaging messaging;
  final DeviceRegistrar registrar;
  final String? Function() authToken;
  final String Function() platform;
  final String Function() appVersion;

  String? _lastToken;
  String? _authIdentity;

  @override
  Future<void> syncAfterAuth() async {
    final sessionToken = authToken();
    if (sessionToken == null || sessionToken.isEmpty) return;
    try {
      final token = await messaging.requestToken();
      if (token == null || token.isEmpty) return;
      await _register(token, sessionToken);
    } catch (_) {
      /* Push registration is best effort and never blocks auth. */
    }
  }

  @override
  Future<void> onTokenRefresh(String token) async {
    final sessionToken = authToken();
    if (sessionToken == null || sessionToken.isEmpty) return;
    if (token.isEmpty) return;
    try {
      await _register(token, sessionToken);
    } catch (_) {
      /* Retried on the next refresh/resume. */
    }
  }

  Future<void> _register(String token, String sessionToken) async {
    if (_lastToken == token && _authIdentity == sessionToken) return;
    await registrar.registerPushDevice(
      fcmToken: token,
      platform: platform(),
      appVersion: appVersion(),
    );
    _lastToken = token;
    _authIdentity = sessionToken;
  }

  @override
  void reset() {
    _lastToken = null;
    _authIdentity = null;
  }
}
