import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class ChatRepository {
  Future<Payload> authorize({Fields body = const {}});
  Future<Payload> conversations({Fields query = const {}});
  Future<Payload> unreadCount({Fields query = const {}});
  Future<Payload> direct(String user);
  Future<Payload> start(String listing, {Fields body = const {}});
  Future<Payload> details(String id, {Fields query = const {}});
  Future<Payload> hide(String id, {Fields body = const {}});
  Future<Payload> messages(String conversationId, {Fields query = const {}});
  Future<Payload> sendText(String conversationId, {Fields body = const {}});
  Future<Payload> sendPhoto(
    String conversation, {
    Fields body = const {},
    required Map<String, Upload> files,
  });
  Future<Payload> markRead(String conversation, {Fields body = const {}});
  Future<Payload> typing(String conversation, {Fields body = const {}});
  Future<Payload> blocked({Fields query = const {}});
  Future<Payload> block(String user, {Fields body = const {}});
  Future<Payload> unblock(String user, {Fields body = const {}});
}
