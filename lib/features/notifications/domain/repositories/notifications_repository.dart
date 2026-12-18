import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class NotificationsRepository {
  Future<Payload> mine({Fields query = const {}});
  Future<Payload> unreadCount({Fields query = const {}});
  Future<Payload> readAll({Fields body = const {}});
  Future<Payload> markRead(String notification, {Fields body = const {}});
}
