import 'dart:async';

import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/push/push_messaging_service.dart';
import 'package:sone_see_yar/core/push/push_payload.dart';
import 'package:sone_see_yar/core/push/url_launcher_service.dart';
import 'package:sone_see_yar/core/storage/token_store.dart';
import 'package:sone_see_yar/features/auth/domain/repositories/device_registrar.dart';
import 'package:sone_see_yar/features/notifications/application/controllers/push_coordinator.dart';
import 'package:sone_see_yar/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:sone_see_yar/features/settings/domain/repositories/settings_repository.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

Fields notificationJson({
  String id = 'N1',
  String type = 'listing.removed',
  String title = 'Listing removed',
  String body = '"Toyota Belta 2008" was removed by our team: Prohibited item',
  String? targetId = 'L1',
  String? url,
  bool isRead = false,
  String? readAt,
  String? createdAt = '2026-11-19T05:00:00+00:00',
}) => {
  'id': id,
  'type': type,
  'title': title,
  'body': body,
  'data': {'id': targetId, 'url': url},
  'is_read': isRead,
  'read_at': readAt,
  'created_at': createdAt,
};

class FakeNotificationsRepository implements NotificationsRepository {
  FakeNotificationsRepository({
    List<Fields>? items,
    this.unread = 0,
    this.perPage = 20,
  }) : items = items ?? [];

  List<Fields> items;
  int unread;
  int perPage;
  final calls = <String>[];
  final queries = <Fields>[];
  final Map<String, List<Object>> errors = {};
  Completer<void>? markReadGate;
  Completer<void>? readAllGate;
  Completer<void>? pageGate;

  Future<void> _fail(String key) async {
    final list = errors[key];
    if (list == null || list.isEmpty) return;
    throw list.removeAt(0);
  }

  @override
  Future<Payload> mine({Fields query = const {}}) async {
    final page = (query['page'] as int?) ?? 1;
    calls.add('mine:$page');
    queries.add({...query});
    final gate = pageGate;
    if (gate != null) await gate.future;
    await _fail('mine');
    final start = (page - 1) * perPage;
    final slice = start >= items.length
        ? <Fields>[]
        : items.sublist(start, (start + perPage).clamp(0, items.length));
    final lastPage = items.isEmpty
        ? 1
        : ((items.length + perPage - 1) ~/ perPage);
    return Payload(
      [
        for (final item in slice) {...item},
      ],
      meta: {
        'current_page': page,
        'per_page': perPage,
        'total': items.length,
        'last_page': lastPage,
      },
    );
  }

  @override
  Future<Payload> unreadCount({Fields query = const {}}) async {
    calls.add('unread');
    await _fail('unread');
    return Payload({'unread': unread});
  }

  @override
  Future<Payload> readAll({Fields body = const {}}) async {
    calls.add('readAll');
    final gate = readAllGate;
    if (gate != null) await gate.future;
    await _fail('readAll');
    final now = DateTime.utc(2026, 11, 19, 5, 10).toIso8601String();
    items = [
      for (final item in items)
        {...item, 'is_read': true, 'read_at': item['read_at'] ?? now},
    ];
    unread = 0;
    return const Payload({
      'unread': 0,
    }, message: 'All notifications marked as read.');
  }

  @override
  Future<Payload> markRead(
    String notification, {
    Fields body = const {},
  }) async {
    calls.add('markRead:$notification');
    final gate = markReadGate;
    if (gate != null) await gate.future;
    final idError = errors['markRead:$notification'];
    if (idError != null && idError.isNotEmpty) throw idError.removeAt(0);
    await _fail('markRead');
    final index = items.indexWhere((item) => item['id'] == notification);
    if (index < 0) {
      throw const AppFailure(
        FailureKind.notFound,
        status: 404,
        code: 'NOT_FOUND',
        message: 'The requested item was not found.',
      );
    }
    final updated = {
      ...items[index],
      'is_read': true,
      'read_at':
          items[index]['read_at'] ??
          DateTime.utc(2026, 11, 19, 5, 10).toIso8601String(),
    };
    items[index] = updated;
    if (unread > 0) unread--;
    return Payload({...updated}, message: 'Notification marked as read.');
  }
}

class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository({this.marketing = true, this.message});

  bool marketing;
  String? message;
  final calls = <String>[];
  final queries = <Fields>[];
  final updateBodies = <Fields>[];
  final Map<String, List<Object>> errors = {};
  Completer<void>? updateGate;

  Future<void> _fail(String key) async {
    final list = errors[key];
    if (list == null || list.isEmpty) return;
    throw list.removeAt(0);
  }

  @override
  Future<Payload> preferences({Fields query = const {}}) async {
    calls.add('preferences');
    queries.add({...query});
    await _fail('preferences');
    return Payload({'marketing': marketing});
  }

  @override
  Future<Payload> update({Fields body = const {}}) async {
    calls.add('update');
    updateBodies.add({...body});
    final gate = updateGate;
    if (gate != null) await gate.future;
    await _fail('update');
    marketing = body['marketing'] as bool? ?? marketing;
    return Payload({
      'marketing': marketing,
    }, message: message ?? 'Notification settings saved.');
  }
}

class FakeDeviceRegistrar implements DeviceRegistrar {
  final registrations =
      <({String fcmToken, String platform, String appVersion})>[];
  Object? error;

  @override
  Future<void> registerPushDevice({
    required String fcmToken,
    required String platform,
    required String appVersion,
  }) async {
    if (error != null) throw error!;
    registrations.add((
      fcmToken: fcmToken,
      platform: platform,
      appVersion: appVersion,
    ));
  }
}

class FakePushMessagingService implements PushMessagingService {
  FakePushMessagingService({
    this.status = PushPermissionStatus.authorized,
    this.requestResult,
    this.token = 'fcm-token-1',
    this.initialMessage,
    this.requestError,
  });

  PushPermissionStatus status;
  PushPermissionStatus? requestResult;
  String? token;
  PushPayload? initialMessage;
  Object? requestError;
  int initializeCalls = 0;
  int permissionCalls = 0;
  int requestPermissionCalls = 0;
  int initialMessageCalls = 0;
  int tokenCalls = 0;

  final _tokenRefresh = StreamController<String>.broadcast();
  final _foreground = StreamController<PushPayload>.broadcast();
  final _opened = StreamController<PushPayload>.broadcast();

  void emitForeground(PushPayload payload) => _foreground.add(payload);
  void emitOpened(PushPayload payload) => _opened.add(payload);
  void emitTokenRefresh(String token) => _tokenRefresh.add(token);

  bool get isDisposed =>
      _tokenRefresh.isClosed || _foreground.isClosed || _opened.isClosed;

  bool get hasStreamListeners =>
      _tokenRefresh.hasListener ||
      _foreground.hasListener ||
      _opened.hasListener;

  Future<void> close() async {
    await _tokenRefresh.close();
    await _foreground.close();
    await _opened.close();
  }

  @override
  Future<void> initialize() async {
    initializeCalls++;
  }

  @override
  Future<PushPermissionStatus> permissionStatus() async {
    permissionCalls++;
    return status;
  }

  @override
  Future<PushPermissionStatus> requestPermission() async {
    requestPermissionCalls++;
    if (requestError != null) throw requestError!;
    final result = requestResult ?? PushPermissionStatus.authorized;
    status = result;
    return result;
  }

  @override
  Future<String?> getToken() async {
    tokenCalls++;
    return token;
  }

  @override
  Stream<String> get onTokenRefresh => _tokenRefresh.stream;

  @override
  Stream<PushPayload> get onForegroundMessage => _foreground.stream;

  @override
  Stream<PushPayload> get onMessageOpenedApp => _opened.stream;

  @override
  Future<PushPayload?> getInitialMessage() async {
    initialMessageCalls++;
    return initialMessage;
  }
}

class FakeUrlLauncherService implements UrlLauncherService {
  FakeUrlLauncherService({this.result = true});
  bool result;
  final opened = <String>[];

  @override
  Future<bool> openExternal(String url) async {
    opened.add(url);
    return result;
  }
}

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.value]);
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> save(String? token) async {
    value = token;
  }
}

class FakePushNavigator implements PushNavigator {
  final events = <String>[];

  @override
  void go(String location) {
    events.add('go:$location');
  }

  @override
  Future<void> push(String location) async {
    events.add('push:$location');
  }
}
