import 'push_messaging_service.dart';
import 'push_payload.dart';

/// Fallback used when Firebase is unavailable for this build or platform.
class NoopPushMessagingService implements PushMessagingService {
  const NoopPushMessagingService();

  @override
  Future<void> initialize() async {}

  @override
  Future<PushPermissionStatus> permissionStatus() async =>
      PushPermissionStatus.unavailable;

  @override
  Future<PushPermissionStatus> requestPermission() async =>
      PushPermissionStatus.unavailable;

  @override
  Future<String?> getToken() async => null;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Stream<PushPayload> get onForegroundMessage => const Stream.empty();

  @override
  Stream<PushPayload> get onMessageOpenedApp => const Stream.empty();

  @override
  Future<PushPayload?> getInitialMessage() async => null;
}
