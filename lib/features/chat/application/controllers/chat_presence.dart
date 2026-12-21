import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/app_router.dart';

final activeChatProvider = NotifierProvider<ActiveChat, String?>(
  ActiveChat.new,
);

class ActiveChat extends Notifier<String?> {
  @override
  String? build() {
    final delegate = ref.watch(routerProvider).routerDelegate;
    String? current() {
      final routes = delegate.currentConfiguration;
      if (routes.isEmpty) return null;
      final parts = Uri.parse(routes.last.matchedLocation).pathSegments;
      return parts.length == 2 &&
              (parts.first == 'chat' || parts.first == 'messages')
          ? parts.last
          : null;
    }

    void update() {
      scheduleMicrotask(() {
        if (ref.mounted) state = current();
      });
    }

    delegate.addListener(update);
    ref.onDispose(() => delegate.removeListener(update));
    return current();
  }
}

final chatForegroundProvider = NotifierProvider<ChatForeground, bool>(
  ChatForeground.new,
);

class ChatForeground extends Notifier<bool> {
  @override
  bool build() {
    final listener = AppLifecycleListener(
      onHide: () => state = false,
      onShow: () => state = true,
      onResume: () => state = true,
    );
    ref.onDispose(listener.dispose);
    final phase = WidgetsBinding.instance.lifecycleState;
    return phase != AppLifecycleState.hidden &&
        phase != AppLifecycleState.paused &&
        phase != AppLifecycleState.detached;
  }
}
