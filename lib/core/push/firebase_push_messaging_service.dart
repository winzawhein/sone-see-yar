import 'package:firebase_messaging/firebase_messaging.dart';

import 'push_messaging_service.dart';
import 'push_payload.dart';

/// Firebase Cloud Messaging implementation of [PushMessagingService].
///
/// The backend registers FCM registration tokens via `POST /me/devices`, so
/// this keeps using the token APIs instead of the newer FID registration APIs.
class FirebasePushMessagingService implements PushMessagingService {
  FirebasePushMessagingService({FirebaseMessaging? messaging})
    : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    // Foreground inbox pushes are shown with the in-app glass banner, so keep
    // the OS from presenting a duplicate while the app is active. Background
    // and terminated pushes still use the system notification payload.
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: false,
      sound: false,
    );
  }

  @override
  Future<PushPermissionStatus> permissionStatus() async {
    final settings = await _messaging.getNotificationSettings();
    return mapNotificationAuthorization(settings.authorizationStatus);
  }

  @override
  Future<PushPermissionStatus> requestPermission() async {
    final settings = await _messaging.requestPermission();
    return mapNotificationAuthorization(settings.authorizationStatus);
  }

  @override
  Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (_) {
      // Token can be temporarily unavailable (e.g. APNs token not ready yet).
      // PushCoordinator retries on token refresh, resume and next auth.
      return null;
    }
  }

  @override
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  Stream<PushPayload> get onForegroundMessage =>
      FirebaseMessaging.onMessage.map(pushPayloadFromRemoteMessage);

  @override
  Stream<PushPayload> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp.map(pushPayloadFromRemoteMessage);

  @override
  Future<PushPayload?> getInitialMessage() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : pushPayloadFromRemoteMessage(message);
  }
}

PushPermissionStatus mapNotificationAuthorization(AuthorizationStatus status) {
  return switch (status) {
    AuthorizationStatus.authorized => PushPermissionStatus.authorized,
    AuthorizationStatus.provisional => PushPermissionStatus.provisional,
    AuthorizationStatus.denied ||
    AuthorizationStatus.deniedPermanently => PushPermissionStatus.denied,
    AuthorizationStatus.notDetermined => PushPermissionStatus.notDetermined,
  };
}

PushPayload pushPayloadFromRemoteMessage(RemoteMessage message) {
  final notification = message.notification;
  return PushPayload.fromRemoteMessageData(
    {
      ...message.data,
      if (message.messageId != null && message.data['message_id'] == null)
        'message_id': message.messageId,
    },
    title: notification?.title,
    body: notification?.body,
  );
}

/// Top-level background handler registered in `bootstrap()` before `runApp`.
///
/// FCM displays `notification` payloads through the OS while the app is in the
/// background or terminated. Taps are delivered to [PushCoordinator] through
/// `getInitialMessage()` / `onMessageOpenedApp`, so no background navigation is
/// needed here.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}
