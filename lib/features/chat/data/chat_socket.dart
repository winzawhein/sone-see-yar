import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

import '../domain/repositories/chat_repository.dart';

typedef ChatEvent = ({String event, Fields data});
ChatEvent decodeFrame(String raw) {
  final message = jsonDecode(raw) as Fields;
  final data = message['data'];
  final body = data is String && data.isNotEmpty ? jsonDecode(data) : data;
  return (
    event: message['event'] as String,
    data: body is Fields ? body : <String, dynamic>{},
  );
}

class ChatSocket {
  ChatSocket(this.repo);
  final ChatRepository repo;
  WebSocketChannel? socket;
  bool closed = false;
  void close() {
    closed = true;
    socket?.sink.close();
  }

  Stream<ChatEvent> listen(
    Fields settings,
    String user,
    String? thread,
  ) async* {
    if (settings['enabled'] != true ||
        settings['driver'] != 'pusher' ||
        settings['scheme'] != 'https') {
      return;
    }
    final uri = Uri(
      scheme: 'wss',
      host: settings['host'],
      port: settings['port'],
      pathSegments: ['app', settings['app_key']],
      queryParameters: {'protocol': '7', 'client': 'flutter', 'version': '1.0'},
    );
    final channels = [
      'private-user.$user',
      if (thread != null) 'private-conversation.$thread',
    ];
    var delay = 1;
    while (!closed) {
      try {
        final ws = WebSocketChannel.connect(uri);
        socket = ws;
        await ws.ready.timeout(const Duration(seconds: 12));
        if (closed) return;
        void emit(String name, Fields data) =>
            ws.sink.add(jsonEncode({'event': name, 'data': data}));
        await for (final frame in ws.stream.timeout(
          const Duration(seconds: 90),
        )) {
          if (closed) return;
          final event = decodeFrame(frame as String);
          switch (event.event) {
            case 'pusher:connection_established':
              for (final channel in channels) {
                final auth = await repo.authorize(
                  body: {
                    'socket_id': event.data['socket_id'],
                    'channel_name': channel,
                  },
                );
                if (closed) return;
                emit('pusher:subscribe', {
                  'channel': channel,
                  'auth': auth.object['auth'],
                });
              }
            case 'pusher:ping':
              emit('pusher:pong', {});
            case 'pusher:error':
              throw const FormatException();
            case 'pusher_internal:subscription_succeeded':
              delay = 1;
              yield (event: 'connected', data: <String, dynamic>{});
            case 'message.created':
            case 'message.read':
            case 'conversation.updated':
            case 'typing':
              if (event.event != 'typing' || event.data['user_id'] != user) {
                yield event;
              }
          }
        }
      } catch (_) {
        /* Recover with bounded backoff while REST remains available. */
      } finally {
        socket?.sink.close();
        socket = null;
      }
      if (closed) return;
      yield (event: 'disconnected', data: <String, dynamic>{});
      await Future<void>.delayed(Duration(seconds: delay));
      delay = (delay * 2).clamp(1, 30);
    }
  }
}
