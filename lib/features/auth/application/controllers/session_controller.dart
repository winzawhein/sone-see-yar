import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/token_store.dart';
import '../../domain/entities/current_user.dart';
import '../providers/auth_providers.dart';
import 'current_user_controller.dart';

final tokenStoreProvider = Provider<TokenStore>((ref) => const TokenStore());

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);

final sessionTokenProvider = Provider<String?>(
  (ref) => ref.watch(sessionProvider).token,
);

final sessionStatusProvider = Provider<SessionStatus>(
  (ref) => ref.watch(sessionProvider).status,
);

enum SessionStatus { restoring, guest, authenticated }

class SessionState {
  const SessionState({required this.status, this.token});
  final SessionStatus status;
  final String? token;

  bool get isAuthenticated => status == SessionStatus.authenticated;
  bool get isGuest => status == SessionStatus.guest;

  static const restoring = SessionState(status: SessionStatus.restoring);
  static const guest = SessionState(status: SessionStatus.guest);
}

class AuthRedirect {
  const AuthRedirect({
    this.next,
    this.reason,
    this.message,
    this.forceLogin = true,
  });

  final String? next;
  final String? reason;
  final String? message;
  final bool forceLogin;
}

class AuthRedirectController extends Notifier<AuthRedirect?> {
  @override
  AuthRedirect? build() => null;

  void set(AuthRedirect redirect) => state = redirect;

  void clear() => state = null;
}

final authRedirectProvider =
    NotifierProvider<AuthRedirectController, AuthRedirect?>(
      AuthRedirectController.new,
    );

class AuthNotice {
  const AuthNotice({this.message, this.code, this.isError = false});
  final String? message;
  final String? code;
  final bool isError;
}

class AuthNoticeController extends Notifier<AuthNotice?> {
  @override
  AuthNotice? build() => null;

  void set(AuthNotice notice) => state = notice;

  void clear() => state = null;
}

final authNoticeProvider = NotifierProvider<AuthNoticeController, AuthNotice?>(
  AuthNoticeController.new,
);

/// Holds the router's authenticated redirect while a registration follow-up
/// (business shop extras + snackbar) is finishing.
final authTransitionHoldProvider = NotifierProvider<AuthTransitionHold, bool>(
  AuthTransitionHold.new,
);

class AuthTransitionHold extends Notifier<bool> {
  @override
  bool build() => false;

  void hold() => state = true;

  void release() => state = false;
}

class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() => SessionState.restoring;

  Future<void> restore() async {
    final token = await ref.read(tokenStoreProvider).read();
    if (token == null || token.isEmpty) {
      state = SessionState.guest;
      return;
    }
    state = SessionState(status: SessionStatus.authenticated, token: token);
    unawaited(_afterAuthenticated());
  }

  Future<void> _afterAuthenticated() async {
    unawaited(_refreshUser());
    unawaited(_syncPush());
  }

  Future<void> _refreshUser() async {
    try {
      await ref.read(currentUserProvider.notifier).refresh();
    } catch (_) {
      /* Screens show retry/offline state; session stays optimistic. */
    }
  }

  Future<void> _syncPush() async {
    try {
      await ref.read(pushTokenSyncProvider).syncAfterAuth();
    } catch (_) {
      /* Best effort. */
    }
  }

  Future<void> save(String token, {CurrentUser? user}) async {
    await ref.read(tokenStoreProvider).save(token);
    state = SessionState(status: SessionStatus.authenticated, token: token);
    ref.read(authRedirectProvider.notifier).clear();
    ref.read(authNoticeProvider.notifier).clear();
    if (user != null) {
      ref.read(currentUserProvider.notifier).setFromAuth(user);
    }
  }

  Future<void> clear() async {
    state = SessionState.guest;
    await ref.read(tokenStoreProvider).save(null);
    ref.read(authNoticeProvider.notifier).clear();
    ref.read(currentUserProvider.notifier).clear();
  }

  /// Clears the local session once, stores the redirect/notice for the login
  /// screen, and ignores duplicate calls from concurrent failed requests.
  Future<void> expire({
    String? reason,
    String? next,
    String? message,
    bool forceLogin = true,
    bool force = false,
  }) async {
    if (!force && state.status != SessionStatus.authenticated) return;
    state = SessionState.guest;
    ref.read(currentUserProvider.notifier).clear();
    ref
        .read(authRedirectProvider.notifier)
        .set(
          AuthRedirect(
            next: next,
            reason: reason,
            message: message,
            forceLogin: forceLogin,
          ),
        );
    if (message != null && message.isNotEmpty) {
      ref
          .read(authNoticeProvider.notifier)
          .set(
            AuthNotice(
              message: message,
              code: reason,
              isError: reason == 'suspended',
            ),
          );
    }
    try {
      await ref.read(tokenStoreProvider).save(null);
    } catch (_) {
      /* Local in-memory session is already cleared. */
    }
  }
}
