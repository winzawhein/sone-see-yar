import '../../../../core/utils/dto_parse.dart';
import '../../../../shared/models/paged_state.dart';
import '../../../../shared/models/payload.dart';
import '../../domain/entities/notification_item.dart';

abstract final class NotificationDto {
  static NotificationItem item(Object? raw) {
    final map = asMap(raw, 'notification');
    final rawData = map['data'];
    final Fields data;
    if (rawData == null) {
      data = const <String, dynamic>{};
    } else if (rawData is Fields) {
      data = rawData;
    } else {
      throw invalidResponse;
    }
    return NotificationItem(
      id: asString(map, 'id', label: 'notification'),
      type: asString(map, 'type', label: 'notification'),
      title: _stringOrEmpty(map, 'title'),
      body: _stringOrEmpty(map, 'body'),
      targetId: _optionalString(data, 'id'),
      url: _optionalString(data, 'url'),
      isRead: asBool(map, 'is_read'),
      readAt: _optionalDate(map, 'read_at'),
      createdAt: _optionalDate(map, 'created_at'),
    );
  }

  static PagedResult<NotificationItem> page(Payload payload) {
    final raw = payload.data;
    if (raw is! List) throw invalidResponse;
    return PagedResult(
      items: [for (final row in raw) item(row)],
      meta: PaginationMeta.fromMap(payload.meta),
    );
  }

  static int unreadCount(Payload payload) {
    final map = asMap(payload.data, 'unread count');
    final value = asOptionalInt(map, 'unread');
    if (value == null) throw invalidResponse;
    return value < 0 ? 0 : value;
  }

  static String _stringOrEmpty(Fields map, String key) {
    final value = map[key];
    if (value == null) return '';
    if (value is String) return value;
    throw invalidResponse;
  }

  static String? _optionalString(Fields map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is String) return value.isEmpty ? null : value;
    throw invalidResponse;
  }

  static DateTime? _optionalDate(Fields map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
