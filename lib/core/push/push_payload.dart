/// Typed representation of the FCM `data` payload used by Sone See Yar.
///
/// All values sent by the backend are strings. Parsing stays tolerant so
/// future keys and scalar types never crash the app.
class PushPayload {
  const PushPayload({
    this.type,
    this.id,
    this.notificationId,
    this.conversationId,
    this.messageId,
    this.url,
    this.title,
    this.body,
  });

  factory PushPayload.fromRemoteMessageData(
    Map<String, dynamic> data, {
    String? title,
    String? body,
  }) {
    String? read(String key) {
      final value = data[key];
      if (value == null) return null;
      if (value is String) return value.isEmpty ? null : value;
      if (value is num || value is bool) return value.toString();
      return null;
    }

    return PushPayload(
      type: read('type'),
      id: read('id'),
      notificationId: read('notification_id'),
      conversationId: read('conversation_id'),
      messageId: read('message_id'),
      url: read('url'),
      title: title ?? read('title'),
      body: body ?? read('body'),
    );
  }

  final String? type;
  final String? id;
  final String? notificationId;
  final String? conversationId;
  final String? messageId;
  final String? url;
  final String? title;
  final String? body;

  String? get conversationKey => conversationId ?? id;

  /// Stable identity used to deduplicate opened messages.
  String get fingerprint => [
    type ?? '',
    id ?? '',
    notificationId ?? '',
    conversationId ?? '',
    messageId ?? '',
    url ?? '',
    title ?? '',
    body ?? '',
  ].join('|');
}
