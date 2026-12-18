import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/notifications_repository.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  const NotificationsRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> mine({Fields query = const {}}) =>
      remote.send(ApiEndpoint.notificationsMine, segments: [], query: query);
  @override
  Future<Payload> unreadCount({Fields query = const {}}) => remote.send(
    ApiEndpoint.notificationsUnreadCount,
    segments: [],
    query: query,
  );
  @override
  Future<Payload> readAll({Fields body = const {}}) =>
      remote.send(ApiEndpoint.notificationsReadAll, segments: [], body: body);
  @override
  Future<Payload> markRead(String notification, {Fields body = const {}}) =>
      remote.send(
        ApiEndpoint.notificationsMarkRead,
        segments: [notification],
        body: body,
      );
}
