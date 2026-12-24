import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/chat_repository.dart';

class ChatRepositoryImpl implements ChatRepository {
  const ChatRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> authorize({Fields body = const {}}) =>
      remote.send(ApiEndpoint.chatAuthorize, segments: [], body: body);
  @override
  Future<Payload> conversations({Fields query = const {}}) =>
      remote.send(ApiEndpoint.chatConversations, segments: [], query: query);
  @override
  Future<Payload> unreadCount({Fields query = const {}}) =>
      remote.send(ApiEndpoint.chatUnreadCount, segments: [], query: query);
  @override
  Future<Payload> direct(String user) =>
      remote.send(ApiEndpoint.chatDirect, segments: [user]);
  @override
  Future<Payload> start(String listing, {Fields body = const {}}) =>
      remote.send(ApiEndpoint.chatStart, segments: [listing], body: body);
  @override
  Future<Payload> details(String id, {Fields query = const {}}) =>
      remote.send(ApiEndpoint.chatDetails, segments: [id], query: query);
  @override
  Future<Payload> hide(String id, {Fields body = const {}}) =>
      remote.send(ApiEndpoint.chatHide, segments: [id], body: body);
  @override
  Future<Payload> messages(String conversationId, {Fields query = const {}}) =>
      remote.send(
        ApiEndpoint.chatMessages,
        segments: [conversationId],
        query: query,
      );
  @override
  Future<Payload> sendText(String conversationId, {Fields body = const {}}) =>
      remote.send(
        ApiEndpoint.chatSendText,
        segments: [conversationId],
        body: body,
      );
  @override
  Future<Payload> sendPhoto(
    String conversation, {
    Fields body = const {},
    required Map<String, Upload> files,
  }) => remote.send(
    ApiEndpoint.chatSendPhoto,
    segments: [conversation],
    body: body,
    files: files,
  );
  @override
  Future<Payload> markRead(String conversation, {Fields body = const {}}) =>
      remote.send(
        ApiEndpoint.chatMarkRead,
        segments: [conversation],
        body: body,
      );
  @override
  Future<Payload> typing(String conversation, {Fields body = const {}}) =>
      remote.send(ApiEndpoint.chatTyping, segments: [conversation], body: body);
  @override
  Future<Payload> blocked({Fields query = const {}}) =>
      remote.send(ApiEndpoint.chatBlocked, segments: [], query: query);
  @override
  Future<Payload> block(String user, {Fields body = const {}}) =>
      remote.send(ApiEndpoint.chatBlock, segments: [user], body: body);
  @override
  Future<Payload> unblock(String user, {Fields body = const {}}) =>
      remote.send(ApiEndpoint.chatUnblock, segments: [user], body: body);
}
