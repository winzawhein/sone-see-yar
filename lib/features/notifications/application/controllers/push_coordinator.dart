import '../../../profile/application/controllers/profile_controller.dart';
import '../../../my_listings/application/controllers/my_listings_controller.dart';
import '../../../my_listings/application/providers/my_listings_providers.dart';

import 'package:sone_see_yar/l10n/strings.dart';

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/push/push_messaging_service.dart';
import '../../../../core/push/push_payload.dart';
import '../../../../core/services/app_notice.dart';
import '../../../../core/services/session.dart';
import '../../../../shared/providers/language.dart';
import '../../../auth/application/controllers/auth_controller.dart';
import '../../../auth/application/providers/auth_providers.dart';
import '../../../chat/application/controllers/chat_controller.dart';
import '../../../chat/application/controllers/chat_presence.dart';
import '../../../chat/data/chat_socket.dart';
import '../../../auth/application/controllers/current_user_controller.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../domain/entities/notification_item.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../../domain/services/notification_deep_link_resolver.dart';
import '../../presentation/utils/alerts_copy.dart';
import '../../presentation/utils/alerts_link_opener.dart';
import '../providers/notifications_providers.dart';
import 'alerts_inbox_controller.dart';
import 'unread_count_controller.dart';

class PushCoordinatorState {
  const PushCoordinatorState({
    this.initialized = false,
    this.permissionLoaded = false,
    this.permissionStatus = PushPermissionStatus.unavailable,
    this.requestingPermission = false,
  });

  final bool initialized;
  final bool permissionLoaded;
  final PushPermissionStatus permissionStatus;
  final bool requestingPermission;

  PushCoordinatorState copyWith({
    bool? initialized,
    bool? permissionLoaded,
    PushPermissionStatus? permissionStatus,
    bool? requestingPermission,
  }) => PushCoordinatorState(
    initialized: initialized ?? this.initialized,
    permissionLoaded: permissionLoaded ?? this.permissionLoaded,
    permissionStatus: permissionStatus ?? this.permissionStatus,
    requestingPermission: requestingPermission ?? this.requestingPermission,
  );
}

abstract interface class PushNavigator {
  void go(String location);
  Future<void> push(String location);
}

class RouterPushNavigator implements PushNavigator {
  const RouterPushNavigator(this.ref);
  final Ref ref;

  @override
  void go(String location) {
    ref.read(routerProvider).go(location);
  }

  @override
  Future<void> push(String location) async {
    await ref.read(routerProvider).push<Object?>(location);
  }
}

final pushNavigatorProvider = Provider<PushNavigator>(
  (ref) => RouterPushNavigator(ref),
);

final pushCoordinatorProvider =
    NotifierProvider<PushCoordinator, PushCoordinatorState>(
      PushCoordinator.new,
    );

class PushCoordinator extends Notifier<PushCoordinatorState> {
  static const _promptedKey = 'push_permission_prompted';

  final _chatIds = <String>{};
  Timer? _inboxRefresh;
  bool _initialized = false;
  bool _disposed = false;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<PushPayload>? _foregroundSubscription;
  StreamSubscription<PushPayload>? _openedSubscription;
  AppLifecycleListener? _lifecycle;
  PushPayload? _pendingInitial;
  final Set<String> _handledFingerprints = {};

  @override
  PushCoordinatorState build() {
    ref.onDispose(() {
      _disposed = true;
      _inboxRefresh?.cancel();
      _tokenSubscription?.cancel();
      _foregroundSubscription?.cancel();
      _openedSubscription?.cancel();
      _lifecycle?.dispose();
      _tokenSubscription = null;
      _foregroundSubscription = null;
      _openedSubscription = null;
      _lifecycle = null;
      _pendingInitial = null;
    });
    ref.listen(activeChatProvider, (_, id) {
      final notice = ref.read(inAppNoticeProvider);
      if (id != null &&
          notice?.payload?.type == NotificationTypes.chatMessage &&
          notice?.payload?.conversationKey == id) {
        ref.read(inAppNoticeProvider.notifier).dismiss();
      }
    });
    ref.listen<SessionState>(sessionProvider, (previous, next) {
      if (previous?.token != next.token) {
        _chatIds.clear();
        _handledFingerprints.clear();
        _inboxRefresh?.cancel();
        if (ref.read(inAppNoticeProvider)?.payload?.type ==
            NotificationTypes.chatMessage) {
          ref.read(inAppNoticeProvider.notifier).dismiss();
        }
      }
      if (next.isAuthenticated &&
          previous?.status != SessionStatus.authenticated) {
        unawaited(_handleAuthenticated());
      }
      if (next.status != SessionStatus.restoring) {
        _drainPending();
      }
    });
    Future<void>.microtask(initialize);
    return const PushCoordinatorState();
  }

  Future<void> initialize() async {
    if (_initialized || _disposed) return;
    _initialized = true;
    final service = ref.read(pushMessagingServiceProvider);
    try {
      await service.initialize();
    } catch (_) {
      /* Push is optional; inbox/settings still work. */
    }
    if (_disposed) return;
    _tokenSubscription = service.onTokenRefresh.listen((token) {
      unawaited(_handleTokenRefresh(token));
    });
    _foregroundSubscription = service.onForegroundMessage.listen((payload) {
      unawaited(_handleForeground(payload));
    });
    _openedSubscription = service.onMessageOpenedApp.listen((payload) {
      unawaited(_handleOpened(payload));
    });
    try {
      _lifecycle = AppLifecycleListener(
        onResume: () => unawaited(_handleResume()),
      );
    } catch (_) {
      /* No binding available (unit tests without a widget binding). */
    }
    final status = await _refreshPermissionStatus();
    if (_disposed) return;
    try {
      final initial = await service.getInitialMessage();
      if (initial != null && !_disposed) _pendingInitial = initial;
    } catch (_) {
      /* Ignore malformed or unavailable initial messages. */
    }
    if (!ref.mounted) return;
    state = state.copyWith(initialized: true);
    _drainPending();
    if (ref.read(sessionProvider).isAuthenticated) {
      unawaited(_handleAuthenticated(knownStatus: status));
    }
  }

  Future<PushPermissionStatus> permissionStatus() => _refreshPermissionStatus();

  Future<PushPermissionStatus> requestPermission() async {
    if (_disposed) return PushPermissionStatus.unavailable;
    final status = await _requestPermissionInternal();
    if (status == PushPermissionStatus.authorized ||
        status == PushPermissionStatus.provisional) {
      await _syncTokenAfterAuth();
    }
    return status;
  }

  /// Handles the foreground banner's View/tap action.
  Future<void> handleForegroundPayload(PushPayload payload) =>
      _handlePushPayload(payload, fromForeground: true);

  Future<PushPermissionStatus> _refreshPermissionStatus() async {
    if (_disposed) return PushPermissionStatus.unavailable;
    PushPermissionStatus status;
    try {
      status = await ref.read(pushMessagingServiceProvider).permissionStatus();
    } catch (_) {
      status = PushPermissionStatus.unavailable;
    }
    if (!_disposed && ref.mounted) {
      state = state.copyWith(permissionStatus: status, permissionLoaded: true);
    }
    return status;
  }

  Future<PushPermissionStatus> _requestPermissionInternal() async {
    if (_disposed) return PushPermissionStatus.unavailable;
    final service = ref.read(pushMessagingServiceProvider);
    if (ref.mounted) state = state.copyWith(requestingPermission: true);
    PushPermissionStatus status;
    try {
      status = await service.requestPermission();
    } catch (_) {
      status = PushPermissionStatus.unavailable;
    }
    await _setPrompted();
    if (!_disposed && ref.mounted) {
      state = state.copyWith(
        permissionStatus: status,
        permissionLoaded: true,
        requestingPermission: false,
      );
    }
    return status;
  }

  Future<void> _handleAuthenticated({PushPermissionStatus? knownStatus}) async {
    if (_disposed) return;
    final status = knownStatus ?? await _refreshPermissionStatus();
    if (_disposed || status == PushPermissionStatus.unavailable) return;
    var effective = status;
    if (status == PushPermissionStatus.notDetermined) {
      final prompted = await _wasPrompted();
      if (!prompted) {
        effective = await _requestPermissionInternal();
      }
    }
    if (effective == PushPermissionStatus.authorized ||
        effective == PushPermissionStatus.provisional) {
      await _syncTokenAfterAuth();
    }
  }

  Future<void> _syncTokenAfterAuth() async {
    if (_disposed) return;
    try {
      await ref.read(pushTokenSyncProvider).syncAfterAuth();
    } catch (_) {
      /* Retried on next token refresh/resume. */
    }
  }

  Future<void> _handleTokenRefresh(String token) async {
    if (_disposed || token.isEmpty) return;
    if (!ref.read(sessionProvider).isAuthenticated) return;
    try {
      await ref.read(pushTokenSyncProvider).onTokenRefresh(token);
    } catch (_) {
      /* Retried on the next refresh/resume. */
    }
  }

  Future<void> _handleResume() async {
    if (_disposed) return;
    if (!ref.read(sessionProvider).isAuthenticated) return;
    unawaited(ref.read(unreadCountProvider.notifier).refresh());
    if (ref.read(chatEnabledProvider)) {
      ref.invalidate(unreadProvider);
      ref.invalidate(inboxProvider);
      final id = ref.read(activeChatProvider);
      if (id != null) ref.invalidate(threadProvider(id));
    }
    final status = await _refreshPermissionStatus();
    if (_disposed) return;
    if (status == PushPermissionStatus.authorized ||
        status == PushPermissionStatus.provisional) {
      await _syncTokenAfterAuth();
    }
  }

  void handleChatEvent(ChatEvent event) {
    if (_disposed ||
        !ref.read(sessionProvider).isAuthenticated ||
        !ref.read(chatEnabledProvider)) {
      return;
    }
    final data = event.data;
    final id = data['conversation_id']?.toString();
    final active = ref.read(activeChatProvider);
    // The private user channel receives listing changes even outside chat.
    if (event.event == 'conversation.updated') {
      // Profile tab totals and points come from the current user response.
      ref.invalidate(profileOverviewProvider);
      ref.invalidate(myListingsCountsProvider);
      ref.invalidate(myListingsProvider(MyListingTab.public));
      ref.invalidate(myListingsProvider(MyListingTab.sold));
    }
    if (event.event == 'message.created') {
      final message = data['message'];
      if (message is! Map || id == null || id.isEmpty) return;
      final sender = message['sender_id']?.toString();
      if (message['is_mine'] == true ||
          (sender != null &&
              sender == ref.read(currentUserProvider).value?.id)) {
        if (active != id) _refreshChatsSoon();
        return;
      }
      final body = message['body'];
      final isPhoto = message['type'] == 'image';
      _receiveChat(
        PushPayload(
          type: NotificationTypes.chatMessage,
          conversationId: id,
          messageId: message['id']?.toString(),
          body: body is String && body.trim().isNotEmpty
              ? body
              : isPhoto
              ? localizedText(ref.read(languageProvider), 'Photo', 'ဓာတ်ပုံ')
              : null,
        ),
        fromSocket: true,
      );
    } else if (event.event == 'conversation.updated' ||
        event.event == 'message.read' ||
        event.event == 'connected') {
      if (active == null || (event.event != 'connected' && active != id)) {
        _refreshChatsSoon();
      }
    }
  }

  void _refreshChatsSoon() {
    if (_inboxRefresh?.isActive == true) return;
    _inboxRefresh = Timer(const Duration(milliseconds: 180), () {
      if (_disposed) return;
      ref.invalidate(unreadProvider);
      ref.invalidate(inboxProvider);
    });
  }

  void _receiveChat(PushPayload payload, {bool fromSocket = false}) {
    if (!ref.read(sessionProvider).isAuthenticated ||
        !ref.read(chatEnabledProvider)) {
      return;
    }
    final id = payload.conversationKey;
    if (id == null || id.isEmpty) return;
    final message = payload.messageId;
    if (message != null && message.isNotEmpty) {
      if (!_chatIds.add('$id:$message')) return;
      if (_chatIds.length > 128) _chatIds.remove(_chatIds.first);
    }
    final active = ref.read(activeChatProvider) == id;
    // The visible thread already batches socket events and marks them read.
    if (fromSocket && active) return;
    if (fromSocket) {
      _refreshChatsSoon();
    } else {
      ref.invalidate(unreadProvider);
      ref.invalidate(inboxProvider);
      ref.invalidate(threadProvider(id));
    }
    if (active || !ref.read(chatForegroundProvider)) return;
    final title = payload.title?.trim();
    ref
        .read(inAppNoticeProvider.notifier)
        .showPush(
          PushPayload(
            type: NotificationTypes.chatMessage,
            conversationId: id,
            messageId: message,
            title: title != null && title.isNotEmpty
                ? title
                : localizedText(
                    ref.read(languageProvider),
                    'New message',
                    'စာအသစ်ရရှိပါသည်',
                  ),
            body: payload.body,
          ),
        );
  }

  Future<void> _handleForeground(PushPayload payload) async {
    if (_disposed) return;
    if (payload.type == NotificationTypes.accountSuspended) {
      await _handleSuspended(payload);
      return;
    }
    if (payload.type == NotificationTypes.chatMessage) {
      _receiveChat(payload);
      return;
    }
    unawaited(ref.read(unreadCountProvider.notifier).refresh());
    ref.invalidate(alertsInboxControllerProvider);
    ref.read(inAppNoticeProvider.notifier).showPush(payload);
  }

  Future<void> _handleOpened(PushPayload payload) async {
    if (_disposed) return;
    if (!_markHandled(payload)) return;
    await _handlePushPayload(payload, fromForeground: false);
  }

  Future<void> _handlePushPayload(
    PushPayload payload, {
    required bool fromForeground,
  }) async {
    if (_disposed) return;
    if (payload.type == NotificationTypes.accountSuspended) {
      await _handleSuspended(payload);
      return;
    }
    if (payload.type == NotificationTypes.chatMessage &&
        !ref.read(chatEnabledProvider)) {
      _showNoticeKey('alerts.chat_unavailable', InAppNoticeKind.warning);
      return;
    }
    final notificationId = payload.notificationId;
    if (notificationId != null &&
        payload.type != NotificationTypes.chatMessage) {
      unawaited(_markPushNotificationRead(notificationId));
    }
    final resolver = ref.read(notificationDeepLinkResolverProvider);
    final intent = resolver.resolvePush(payload);
    switch (intent) {
      case SignOutSuspendedIntent():
        await _handleSuspended(payload);
      case GoRouteIntent(:final location):
        _navigate(location, push: fromForeground);
      case ExternalUrlIntent(:final url):
        await _openExternal(url);
      case StayOnAlertsIntent(:final noticeKey):
        if (noticeKey != null) {
          _showNoticeKey(noticeKey, InAppNoticeKind.warning);
        }
    }
  }

  Future<void> _markPushNotificationRead(String id) async {
    final unread = ref.read(unreadCountProvider.notifier);
    unread.decrement();
    try {
      await ref.read(notificationsRepositoryProvider).markReadItem(id);
    } catch (_) {
      await unread.refresh();
    }
  }

  Future<void> _handleSuspended(PushPayload payload) async {
    if (_disposed) return;
    ref.read(unreadCountProvider.notifier).setCount(0);
    try {
      await ref
          .read(authSessionServiceProvider)
          .clearLocal(
            reason: 'suspended',
            message: payload.body,
            forceLogin: true,
          );
    } catch (_) {
      /* Local caches are still cleared best-effort. */
    }
    if (_disposed) return;
    _navigate('/login?reason=suspended', push: false);
  }

  Future<void> _openExternal(String url) async {
    final opened = await ref.read(urlLauncherServiceProvider).openExternal(url);
    if (opened || _disposed) return;
    BuildContext? context;
    try {
      context = ref
          .read(routerProvider)
          .routerDelegate
          .navigatorKey
          .currentContext;
    } catch (_) {
      context = null;
    }
    if (context != null && context.mounted) {
      await showAnnouncementLinkDialog(context, url);
    } else if (ref.mounted) {
      ref
          .read(inAppNoticeProvider.notifier)
          .showMessage(url, kind: InAppNoticeKind.info);
    }
  }

  void _navigate(String location, {required bool push}) {
    if (_disposed) return;
    try {
      final navigator = ref.read(pushNavigatorProvider);
      if (push) {
        unawaited(navigator.push(location));
      } else {
        navigator.go(location);
      }
    } catch (_) {
      /* Router not ready; navigation resumes on the next app session. */
    }
  }

  void _showNoticeKey(String key, InAppNoticeKind kind) {
    if (!ref.mounted) return;
    final locale = ref.read(languageProvider);
    ref
        .read(inAppNoticeProvider.notifier)
        .showMessage(alertsText(locale, key), kind: kind);
  }

  void _drainPending() {
    if (_disposed) return;
    final payload = _pendingInitial;
    if (payload == null) return;
    if (ref.read(sessionProvider).status == SessionStatus.restoring) return;
    _pendingInitial = null;
    Future<void>.microtask(() async {
      if (_disposed || !_markHandled(payload)) return;
      await _handlePushPayload(payload, fromForeground: false);
    });
  }

  bool _markHandled(PushPayload payload) {
    final fingerprint = payload.fingerprint;
    if (_handledFingerprints.contains(fingerprint)) return false;
    _handledFingerprints.add(fingerprint);
    if (_handledFingerprints.length > 32) {
      _handledFingerprints.remove(_handledFingerprints.first);
    }
    return true;
  }

  Future<bool> _wasPrompted() async {
    try {
      return await SharedPreferencesAsync().getBool(_promptedKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _setPrompted() async {
    try {
      await SharedPreferencesAsync().setBool(_promptedKey, true);
    } catch (_) {
      /* Non-persistent storage still avoids repeated prompts in this run. */
    }
  }
}
