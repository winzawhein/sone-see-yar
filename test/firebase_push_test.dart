import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/core/push/firebase_push_messaging_service.dart';
import 'package:sone_see_yar/core/push/noop_push_messaging_service.dart';
import 'package:sone_see_yar/core/push/push_messaging_service.dart';
import 'package:sone_see_yar/core/push/push_providers.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_states.dart';
import 'package:sone_see_yar/shared/widgets/glass_skeleton.dart';

void main() {
  test('push service falls back to no-op until Firebase is ready', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(firebaseReadyProvider), isFalse);
    expect(
      container.read(pushMessagingServiceProvider),
      isA<NoopPushMessagingService>(),
    );
  });

  group('Firebase push mapping', () {
    test('maps FCM authorization statuses', () {
      expect(
        mapNotificationAuthorization(AuthorizationStatus.authorized),
        PushPermissionStatus.authorized,
      );
      expect(
        mapNotificationAuthorization(AuthorizationStatus.provisional),
        PushPermissionStatus.provisional,
      );
      expect(
        mapNotificationAuthorization(AuthorizationStatus.denied),
        PushPermissionStatus.denied,
      );
      expect(
        mapNotificationAuthorization(AuthorizationStatus.deniedPermanently),
        PushPermissionStatus.denied,
      );
      expect(
        mapNotificationAuthorization(AuthorizationStatus.notDetermined),
        PushPermissionStatus.notDetermined,
      );
    });

    test('maps foreground and opened remote messages to PushPayload', () {
      const message = RemoteMessage(
        data: {'type': 'listing.removed', 'id': 'L1', 'notification_id': 'N1'},
        notification: RemoteNotification(
          title: 'Listing removed',
          body: 'Removed by team',
        ),
      );
      final payload = pushPayloadFromRemoteMessage(message);
      expect(payload.type, 'listing.removed');
      expect(payload.id, 'L1');
      expect(payload.notificationId, 'N1');
      expect(payload.title, 'Listing removed');
      expect(payload.body, 'Removed by team');

      const chat = RemoteMessage(
        data: {
          'type': 'chat.message',
          'id': 'C1',
          'conversation_id': 'C2',
          'title': 'Seller',
          'body': 'Hello',
        },
      );
      final chatPayload = pushPayloadFromRemoteMessage(chat);
      expect(chatPayload.type, 'chat.message');
      expect(chatPayload.conversationId, 'C2');
      expect(chatPayload.conversationKey, 'C2');
      expect(chatPayload.title, 'Seller');
      expect(chatPayload.body, 'Hello');
    });

    test('background handler completes without side effects', () async {
      await firebaseMessagingBackgroundHandler(const RemoteMessage());
    });
  });

  group('Unified shimmer', () {
    testWidgets('GlassSkeleton and GlassLoading use the same sweep shimmer', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: Column(
                children: [
                  GlassSkeleton(height: 64, rows: 2),
                  GlassLoading(cards: 1, cardHeight: 88),
                ],
              ),
            ),
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(GlassSkeleton),
          matching: find.byType(GlassShimmer),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(GlassLoading),
          matching: find.byType(GlassShimmer),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(GlassShimmer),
          matching: find.byType(ShaderMask),
        ),
        findsNWidgets(2),
      );
    });
  });
}
