import '../../../../shared/models/paged_state.dart';
import '../../../../shared/models/payload.dart';
import '../../data/models/notification_dto.dart';
import '../entities/notification_item.dart';

abstract interface class NotificationsRepository {
  Future<Payload> mine({Fields query = const {}});
  Future<Payload> unreadCount({Fields query = const {}});
  Future<Payload> readAll({Fields body = const {}});
  Future<Payload> markRead(String notification, {Fields body = const {}});
}

/// Typed operations layered on the legacy payload contract so existing fakes
/// and contract tests keep working.
extension NotificationsRepositoryTyped on NotificationsRepository {
  Future<PagedResult<NotificationItem>> fetchPage({int page = 1}) async {
    final payload = await mine(query: {'page': page});
    return NotificationDto.page(payload);
  }

  Future<int> fetchUnreadCount() async {
    final payload = await unreadCount();
    return NotificationDto.unreadCount(payload);
  }

  Future<NotificationItem> markReadItem(String id) async {
    final payload = await markRead(id);
    return NotificationDto.item(payload.data);
  }

  Future<String?> markAllReadItems() async {
    final payload = await readAll();
    return payload.message;
  }
}
