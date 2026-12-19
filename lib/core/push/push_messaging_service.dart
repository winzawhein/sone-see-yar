import 'push_payload.dart';

enum PushPermissionStatus {
  authorized,
  provisional,
  denied,
  notDetermined,
  unavailable,
}

/// Platform push boundary. The app uses [FirebasePushMessagingService] when
/// Firebase is ready, falling back to [NoopPushMessagingService].
abstract interface class PushMessagingService {
  Future<void> initialize();
  Future<PushPermissionStatus> permissionStatus();
  Future<PushPermissionStatus> requestPermission();
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;
  Stream<PushPayload> get onForegroundMessage;
  Stream<PushPayload> get onMessageOpenedApp;
  Future<PushPayload?> getInitialMessage();
}
