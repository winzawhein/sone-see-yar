import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/push/push_payload.dart';
import 'package:sone_see_yar/core/utils/date_format.dart';
import 'package:sone_see_yar/features/notifications/data/models/notification_dto.dart';
import 'package:sone_see_yar/features/notifications/domain/entities/notification_item.dart';
import 'package:sone_see_yar/features/notifications/domain/entities/notification_target.dart';
import 'package:sone_see_yar/features/notifications/domain/services/notification_deep_link_resolver.dart';
import 'package:sone_see_yar/features/notifications/presentation/utils/alerts_copy.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

import 'alerts_test_support.dart';

void main() {
  group('PushPayload', () {
    test('parses marketplace payloads with and without id', () {
      final withId = PushPayload.fromRemoteMessageData(
        {'type': 'listing.removed', 'id': 'L1', 'notification_id': 'N1'},
        title: 'Listing removed',
        body: 'Removed by team',
      );
      expect(withId.type, 'listing.removed');
      expect(withId.id, 'L1');
      expect(withId.notificationId, 'N1');
      expect(withId.title, 'Listing removed');
      expect(withId.body, 'Removed by team');
      expect(withId.conversationId, isNull);

      final withoutId = PushPayload.fromRemoteMessageData({
        'type': 'account.suspended',
        'notification_id': 'N2',
      });
      expect(withoutId.id, isNull);
      expect(withoutId.notificationId, 'N2');
    });

    test('parses announcements, chat and unknown keys', () {
      final announcement = PushPayload.fromRemoteMessageData({
        'type': 'announcement',
        'url': 'https://www.soneseeyar.com/news',
        'notification_id': 'N3',
      });
      expect(announcement.url, 'https://www.soneseeyar.com/news');
      expect(announcement.id, isNull);

      final chat = PushPayload.fromRemoteMessageData({
        'type': 'chat.message',
        'id': 'C1',
        'conversation_id': 'C1',
        'collapse_key': 'chat.C1',
        'extra': {'nested': true},
      });
      expect(chat.conversationId, 'C1');
      expect(chat.conversationKey, 'C1');
      expect(chat.notificationId, isNull);
    });

    test('coerces scalar values and ignores null or complex values', () {
      final payload = PushPayload.fromRemoteMessageData({
        'type': 'order.paid',
        'id': 1234,
        'notification_id': true,
        'url': null,
        'conversation_id': ['nope'],
      });
      expect(payload.type, 'order.paid');
      expect(payload.id, '1234');
      expect(payload.notificationId, 'true');
      expect(payload.url, isNull);
      expect(payload.conversationId, isNull);

      final empty = PushPayload.fromRemoteMessageData(const {});
      expect(empty.type, isNull);
      expect(empty.id, isNull);
      expect(empty.title, isNull);
      expect(empty.body, isNull);
    });

    test('fingerprint distinguishes payload variants', () {
      final a = PushPayload.fromRemoteMessageData({
        'type': 'listing.removed',
        'id': 'L1',
        'notification_id': 'N1',
      });
      final b = PushPayload.fromRemoteMessageData({
        'type': 'listing.removed',
        'id': 'L2',
        'notification_id': 'N1',
      });
      final aAgain = PushPayload.fromRemoteMessageData({
        'type': 'listing.removed',
        'id': 'L1',
        'notification_id': 'N1',
      });
      expect(a.fingerprint, aAgain.fingerprint);
      expect(a.fingerprint, isNot(b.fingerprint));
    });
  });

  group('NotificationDto', () {
    test(
      'parses items with null dates, unknown types and null data fields',
      () {
        final item = NotificationDto.item({
          'id': 'N1',
          'type': 'future.type',
          'title': 'Future',
          'body': '',
          'data': {'id': null, 'url': null},
          'is_read': true,
          'read_at': null,
          'created_at': null,
        });
        expect(item.id, 'N1');
        expect(item.type, 'future.type');
        expect(item.title, 'Future');
        expect(item.body, '');
        expect(item.targetId, isNull);
        expect(item.url, isNull);
        expect(item.isRead, isTrue);
        expect(item.readAt, isNull);
        expect(item.createdAt, isNull);
      },
    );

    test('parses paginated page meta and unread count', () {
      final page = NotificationDto.page(
        Payload(
          [notificationJson(id: 'N1'), notificationJson(id: 'N2')],
          meta: {
            'current_page': 2,
            'per_page': 20,
            'total': 42,
            'last_page': 3,
          },
        ),
      );
      expect(page.items.map((e) => e.id), ['N1', 'N2']);
      expect(page.meta.currentPage, 2);
      expect(page.meta.lastPage, 3);
      expect(page.meta.total, 42);
      expect(page.meta.hasMore, isTrue);

      expect(NotificationDto.unreadCount(const Payload({'unread': 7})), 7);
      expect(NotificationDto.unreadCount(const Payload({'unread': -2})), 0);
      expect(
        () => NotificationDto.unreadCount(const Payload([])),
        throwsA(isA<AppFailure>()),
      );
      expect(
        () => NotificationDto.page(const Payload({'not': 'list'})),
        throwsA(isA<AppFailure>()),
      );
    });
  });

  group('NotificationDeepLinkResolver', () {
    NotificationDeepLinkResolver resolver({
      bool billing = true,
      bool chat = true,
    }) => NotificationDeepLinkResolver(
      billingEnabled: billing,
      chatEnabled: chat,
    );

    GoRouteIntent go(DeepLinkIntent intent) {
      expect(intent, isA<GoRouteIntent>());
      return intent as GoRouteIntent;
    }

    test('maps listing and featured types', () {
      final r = resolver();
      expect(
        go(r.resolveTarget(const NotificationTarget(type: 'listing.removed')))
            .location,
        '/profile?tab=rejected',
      );
      expect(
        go(r.resolveTarget(const NotificationTarget(type: 'listing.expiring')))
            .location,
        '/profile?tab=public',
      );
      expect(
        go(r.resolveTarget(const NotificationTarget(type: 'listing.expired')))
            .location,
        '/profile?tab=public',
      );
      expect(
        go(
          r.resolveTarget(
            const NotificationTarget(type: 'featured.started', id: 'L 1'),
          ),
        ).location,
        '/listings/L%201',
      );
      expect(
        go(
          r.resolveTarget(
            const NotificationTarget(type: 'featured.ended', id: 'L1'),
          ),
        ).location,
        '/listings/L1',
      );
      final missing = r.resolveTarget(
        const NotificationTarget(type: 'featured.started'),
      );
      expect(missing, isA<StayOnAlertsIntent>());
    });

    test('maps orders with billing flag and missing id', () {
      final on = resolver(billing: true);
      expect(
        go(
          on.resolveTarget(
            const NotificationTarget(type: 'order.paid', id: 'O1'),
          ),
        ).location,
        '/profile/orders/O1',
      );
      expect(
        go(
          on.resolveTarget(
            const NotificationTarget(type: 'order.rejected', id: 'O/2'),
          ),
        ).location,
        '/profile/orders/O%2F2',
      );
      final off = resolver(billing: false);
      final stay = off.resolveTarget(
        const NotificationTarget(type: 'order.paid', id: 'O1'),
      );
      expect(stay, isA<StayOnAlertsIntent>());
      expect(
        (stay as StayOnAlertsIntent).noticeKey,
        'alerts.orders_unavailable',
      );
      final missingId = on.resolveTarget(
        const NotificationTarget(type: 'order.paid'),
      );
      expect(missingId, isA<StayOnAlertsIntent>());
    });

    test('maps announcements: https, internal allowlist and rejection', () {
      final r = resolver();
      final external = r.resolveTarget(
        const NotificationTarget(
          type: 'announcement',
          url: 'https://www.soneseeyar.com/promo',
        ),
      );
      expect(external, isA<ExternalUrlIntent>());
      expect(
        (external as ExternalUrlIntent).url,
        'https://www.soneseeyar.com/promo',
      );

      for (final path in [
        '/',
        '/home',
        '/profile?tab=public',
        '/alerts',
        '/alerts/settings',
        '/notifications',
        '/settings',
        '/listings/L1',
        '/shops/aung',
        '/pages/terms',
        '/messages/C1',
        '/chat/C1',
        '/search',
        '/sell',
        '/publish',
      ]) {
        final intent = r.resolveTarget(
          NotificationTarget(type: 'announcement', url: path),
        );
        expect(intent, isA<GoRouteIntent>(), reason: path);
        expect((intent as GoRouteIntent).location, path, reason: path);
      }

      for (final bad in [
        'http://www.soneseeyar.com/promo',
        'javascript:alert(1)',
        '//evil.example/path',
        'profile',
        '/admin',
        '/pages/../evil',
        '/listings/',
        '/listings//evil',
        'https://',
        '',
      ]) {
        final intent = r.resolveTarget(
          NotificationTarget(type: 'announcement', url: bad),
        );
        expect(intent, isA<StayOnAlertsIntent>(), reason: bad);
      }

      expect(
        r.resolveTarget(const NotificationTarget(type: 'announcement')),
        isA<StayOnAlertsIntent>(),
      );
    });

    test('maps suspended, chat and unknown types', () {
      final r = resolver();
      expect(
        r.resolveTarget(const NotificationTarget(type: 'account.suspended')),
        isA<SignOutSuspendedIntent>(),
      );
      expect(
        go(
          r.resolveTarget(
            const NotificationTarget(
              type: 'chat.message',
              id: 'C1',
              conversationId: 'C2',
            ),
          ),
        ).location,
        '/messages/C2',
      );
      expect(
        go(
          r.resolveTarget(
            const NotificationTarget(type: 'chat.message', id: 'C1'),
          ),
        ).location,
        '/messages/C1',
      );
      final disabled = resolver(
        chat: false,
      ).resolveTarget(const NotificationTarget(type: 'chat.message', id: 'C1'));
      expect(disabled, isA<StayOnAlertsIntent>());
      expect(
        (disabled as StayOnAlertsIntent).noticeKey,
        'alerts.chat_unavailable',
      );
      expect(
        r.resolveTarget(const NotificationTarget(type: 'chat.message')),
        isA<StayOnAlertsIntent>(),
      );
      expect(
        r.resolveTarget(const NotificationTarget(type: 'future.unknown')),
        isA<StayOnAlertsIntent>(),
      );
      expect(
        r.resolveItem(
          const NotificationItem(
            id: 'N1',
            type: 'unknown',
            title: 'T',
            body: 'B',
          ),
        ),
        isA<StayOnAlertsIntent>(),
      );
      expect(
        r.resolvePush(const PushPayload(type: 'listing.expired')),
        isA<GoRouteIntent>(),
      );
    });
  });

  group('Formatting', () {
    test('formats Asia/Yangon timestamps with rollover and locales', () {
      final utc = DateTime.parse('2026-11-19T05:00:00+00:00');
      expect(formatAlertTimestamp(utc, 'en'), '19 Nov 2026, 11:30');
      expect(formatAlertTimestamp(null, 'en'), '');
      final rollover = DateTime.parse('2026-12-31T18:00:00Z');
      expect(formatAlertTimestamp(rollover, 'en'), '1 Jan 2027, 00:30');
      expect(
        formatYangonLocalized(utc, locale: 'my', pattern: 'd MMM yyyy, HH:mm'),
        '19 နို 2026, 11:30',
      );
      expect(
        formatYangon(utc, pattern: 'yyyy-MM-dd HH:mm'),
        '2026-11-19 11:30',
      );
    });

    test('caps unread badge text', () {
      expect(formatUnreadBadge(0), '0');
      expect(formatUnreadBadge(5), '5');
      expect(formatUnreadBadge(99), '99');
      expect(formatUnreadBadge(100), '99+');
      expect(formatUnreadBadge(120), '99+');
    });
  });
}
