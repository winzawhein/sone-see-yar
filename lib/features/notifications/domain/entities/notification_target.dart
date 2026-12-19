import '../../../../core/push/push_payload.dart';
import 'notification_item.dart';

/// Normalized deep-link input shared by inbox items and push payloads.
class NotificationTarget {
  const NotificationTarget({
    required this.type,
    this.id,
    this.url,
    this.conversationId,
  });

  factory NotificationTarget.fromItem(NotificationItem item) =>
      NotificationTarget(type: item.type, id: item.targetId, url: item.url);

  factory NotificationTarget.fromPush(PushPayload payload) =>
      NotificationTarget(
        type: payload.type,
        id: payload.id,
        url: payload.url,
        conversationId: payload.conversationId,
      );

  final String? type;
  final String? id;
  final String? url;
  final String? conversationId;

  String? get chatConversationId {
    final value = conversationId ?? id;
    return value == null || value.isEmpty ? null : value;
  }
}
