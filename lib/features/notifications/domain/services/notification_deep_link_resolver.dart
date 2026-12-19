import '../../../../core/push/push_payload.dart';
import '../entities/notification_item.dart';
import '../entities/notification_target.dart';

sealed class DeepLinkIntent {
  const DeepLinkIntent();
}

class GoRouteIntent extends DeepLinkIntent {
  const GoRouteIntent(this.location, {this.replace = false});
  final String location;
  final bool replace;
}

class ExternalUrlIntent extends DeepLinkIntent {
  const ExternalUrlIntent(this.url);
  final String url;
}

class StayOnAlertsIntent extends DeepLinkIntent {
  const StayOnAlertsIntent({this.noticeKey});
  final String? noticeKey;
}

class SignOutSuspendedIntent extends DeepLinkIntent {
  const SignOutSuspendedIntent({this.message});
  final String? message;
}

class NotificationDeepLinkResolver {
  const NotificationDeepLinkResolver({
    required this.billingEnabled,
    required this.chatEnabled,
  });

  final bool billingEnabled;
  final bool chatEnabled;

  DeepLinkIntent resolve(NotificationTarget target) => resolveTarget(target);

  DeepLinkIntent resolveTarget(NotificationTarget target) {
    final type = target.type;
    final id = target.id;
    switch (type) {
      case NotificationTypes.listingRemoved:
        return const GoRouteIntent('/profile?tab=rejected');
      case NotificationTypes.listingExpiring:
      case NotificationTypes.listingExpired:
        return const GoRouteIntent('/profile?tab=public');
      case NotificationTypes.orderPaid:
      case NotificationTypes.orderRejected:
        if (billingEnabled && id != null && id.isNotEmpty) {
          return GoRouteIntent('/profile/orders/${_encode(id)}');
        }
        return const StayOnAlertsIntent(noticeKey: 'alerts.orders_unavailable');
      case NotificationTypes.featuredStarted:
      case NotificationTypes.featuredEnded:
        if (id != null && id.isNotEmpty) {
          return GoRouteIntent('/listings/${_encode(id)}');
        }
        return const StayOnAlertsIntent();
      case NotificationTypes.announcement:
        return _resolveAnnouncement(target.url);
      case NotificationTypes.accountSuspended:
        return const SignOutSuspendedIntent();
      case NotificationTypes.chatMessage:
        if (!chatEnabled) {
          return const StayOnAlertsIntent(noticeKey: 'alerts.chat_unavailable');
        }
        final conversation = target.chatConversationId;
        if (conversation != null && conversation.isNotEmpty) {
          return GoRouteIntent('/messages/${_encode(conversation)}');
        }
        return const StayOnAlertsIntent();
      default:
        return const StayOnAlertsIntent();
    }
  }

  DeepLinkIntent resolveItem(NotificationItem item) =>
      resolveTarget(NotificationTarget.fromItem(item));

  DeepLinkIntent resolvePush(PushPayload payload) =>
      resolveTarget(NotificationTarget.fromPush(payload));

  DeepLinkIntent _resolveAnnouncement(String? rawUrl) {
    final value = rawUrl?.trim();
    if (value == null || value.isEmpty) return const StayOnAlertsIntent();
    final uri = Uri.tryParse(value);
    if (uri == null) return const StayOnAlertsIntent();
    if (uri.scheme == 'https' && uri.host.isNotEmpty) {
      return ExternalUrlIntent(value);
    }
    if (uri.hasScheme || uri.hasAuthority || uri.userInfo.isNotEmpty) {
      return const StayOnAlertsIntent();
    }
    if (!value.startsWith('/') ||
        value.startsWith('//') ||
        value.contains('\\')) {
      return const StayOnAlertsIntent();
    }
    final path = uri.path;
    if (!_allowedInternalPath(path)) return const StayOnAlertsIntent();
    if (path != '/') {
      final segments = path.split('/').skip(1);
      if (segments.any((s) => s.isEmpty || s == '.' || s == '..')) {
        return const StayOnAlertsIntent();
      }
    }
    final location = uri.hasQuery ? '$path?${uri.query}' : path;
    return GoRouteIntent(location);
  }

  static bool _allowedInternalPath(String path) {
    const exact = {
      '/',
      '/home',
      '/profile',
      '/favorites',
      '/alerts',
      '/notifications',
      '/settings',
      '/search',
      '/sell',
      '/publish',
      '/chat',
      '/messages',
    };
    if (exact.contains(path)) return true;
    const prefixes = [
      '/profile/',
      '/alerts/',
      '/listings/',
      '/shops/',
      '/pages/',
      '/messages/',
      '/chat/',
    ];
    return prefixes.any(
      (prefix) => path.startsWith(prefix) && path.length > prefix.length,
    );
  }

  static String _encode(String value) => Uri.encodeComponent(value);
}
