import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/services/app_notice.dart';
import '../../../../core/services/session.dart';
import '../../../../shared/providers/language.dart';
import '../../domain/entities/alerts_inbox_state.dart';
import '../../domain/entities/notification_item.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../../presentation/utils/alerts_copy.dart';
import '../providers/notifications_providers.dart';
import 'unread_count_controller.dart';

enum MarkReadOutcome { skipped, ok, removed, failed }

final alertsInboxControllerProvider =
    AsyncNotifierProvider.autoDispose<AlertsInboxController, AlertsInboxState>(
      AlertsInboxController.new,
      retry: (_, _) => null,
    );

class AlertsInboxController extends AsyncNotifier<AlertsInboxState> {
  int _generation = 0;
  bool _loadingMore = false;

  @override
  Future<AlertsInboxState> build() async {
    ref.watch(languageProvider);
    final token = ref.watch(sessionTokenProvider);
    if (token == null) {
      throw const AppFailure(FailureKind.unauthorized, status: 401);
    }
    final result = await ref
        .read(notificationsRepositoryProvider)
        .fetchPage(page: 1);
    unawaited(ref.read(unreadCountProvider.notifier).refresh());
    return AlertsInboxState(items: result.items, meta: result.meta);
  }

  Future<void> refresh() async {
    final current = state.value;
    if (current == null) {
      ref.invalidateSelf();
      return;
    }
    final generation = ++_generation;
    _loadingMore = false;
    try {
      final result = await ref
          .read(notificationsRepositoryProvider)
          .fetchPage(page: 1);
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          items: result.items,
          meta: result.meta,
          loadingMore: false,
          clearLoadMoreError: true,
          clearRefreshError: true,
          clearActionError: true,
        ),
      );
      await ref.read(unreadCountProvider.notifier).refresh();
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(loadingMore: false, refreshError: error),
      );
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null ||
        current.disabled ||
        _loadingMore ||
        !current.hasMore) {
      return;
    }
    _loadingMore = true;
    final generation = _generation;
    state = AsyncData(
      current.copyWith(loadingMore: true, clearLoadMoreError: true),
    );
    try {
      final nextPage = current.meta!.currentPage + 1;
      final result = await ref
          .read(notificationsRepositoryProvider)
          .fetchPage(page: nextPage);
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      final ids = latest.items.map((item) => item.id).toSet();
      state = AsyncData(
        latest.copyWith(
          items: [
            ...latest.items,
            ...result.items.where((item) => ids.add(item.id)),
          ],
          meta: result.meta,
          loadingMore: false,
        ),
      );
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(loadingMore: false, loadMoreError: error),
      );
    } finally {
      _loadingMore = false;
    }
  }

  Future<MarkReadOutcome> markReadOptimistic(String id) async {
    final current = state.value;
    if (current == null) return MarkReadOutcome.skipped;
    final index = current.items.indexWhere((item) => item.id == id);
    if (index < 0) return MarkReadOutcome.skipped;
    final item = current.items[index];
    if (item.isRead) return MarkReadOutcome.skipped;

    final notice = ref.read(inAppNoticeProvider.notifier);
    final unread = ref.read(unreadCountProvider.notifier);
    final locale = ref.read(languageProvider);
    final previousCount = ref.read(unreadCountProvider);
    final optimistic = item.copyWith(
      isRead: true,
      readAt: DateTime.now().toUtc(),
    );
    _mutate(
      (state) => state.copyWith(
        items: _replace(state.items, id, optimistic),
        pendingReadIds: {...state.pendingReadIds, id},
      ),
    );
    unread.decrement();

    try {
      final updated = await ref
          .read(notificationsRepositoryProvider)
          .markReadItem(id);
      if (ref.mounted) {
        final readItem = updated.copyWith(
          isRead: true,
          readAt: updated.readAt ?? DateTime.now().toUtc(),
        );
        _mutate(
          (state) => state.copyWith(
            items: _replace(state.items, id, readItem),
            pendingReadIds: {...state.pendingReadIds}..remove(id),
          ),
        );
      }
      return MarkReadOutcome.ok;
    } on AppFailure catch (error) {
      final removed = error.kind == FailureKind.notFound || error.status == 404;
      if (removed) {
        if (ref.mounted) {
          _mutate(
            (state) => state.copyWith(
              items: state.items.where((item) => item.id != id).toList(),
              pendingReadIds: {...state.pendingReadIds}..remove(id),
            ),
          );
        }
        unawaited(unread.refresh());
        notice.showMessage(
          alertsText(locale, 'alerts.not_found'),
          kind: InAppNoticeKind.warning,
        );
        return MarkReadOutcome.removed;
      }
      _rollbackRead(id, item, previousCount, notice, unread, locale, error);
      return MarkReadOutcome.failed;
    } catch (_) {
      _rollbackRead(
        id,
        item,
        previousCount,
        notice,
        unread,
        locale,
        const AppFailure(FailureKind.server),
      );
      return MarkReadOutcome.failed;
    }
  }

  void _rollbackRead(
    String id,
    NotificationItem item,
    int previousCount,
    InAppNoticeController notice,
    UnreadCountController unread,
    String locale,
    AppFailure failure,
  ) {
    var othersPending = false;
    if (ref.mounted) {
      _mutate((state) {
        final pending = {...state.pendingReadIds}..remove(id);
        othersPending = pending.isNotEmpty;
        return state.copyWith(
          items: _replace(state.items, id, item),
          pendingReadIds: pending,
          actionError: null,
        );
      });
    }
    if (othersPending) {
      unawaited(unread.refresh());
    } else {
      unread.restore(previousCount);
    }
    final server = failure.message;
    final message = server != null && server.isNotEmpty
        ? server
        : alertsText(locale, 'alerts.mark_read_failed');
    notice.showMessage(message, kind: InAppNoticeKind.error);
  }

  Future<bool> markAllRead() async {
    final current = state.value;
    if (current == null || current.markingAll) return false;
    final hasUnread = current.items.any((item) => !item.isRead);
    if (!hasUnread) return false;

    final locale = ref.read(languageProvider);
    final notice = ref.read(inAppNoticeProvider.notifier);
    final unread = ref.read(unreadCountProvider.notifier);
    final previousItems = current.items;
    final previousUnread = ref.read(unreadCountProvider);
    final now = DateTime.now().toUtc();
    state = AsyncData(
      current.copyWith(
        items: [
          for (final item in current.items)
            item.isRead ? item : item.copyWith(isRead: true, readAt: now),
        ],
        markingAll: true,
        clearActionError: true,
      ),
    );
    unread.setCount(0);

    try {
      final message = await ref
          .read(notificationsRepositoryProvider)
          .markAllReadItems();
      if (ref.mounted) {
        final latest = state.value ?? current;
        state = AsyncData(
          latest.copyWith(markingAll: false, clearActionError: true),
        );
      }
      final success = message != null && message.isNotEmpty
          ? message
          : alertsText(locale, 'alerts.mark_all_success');
      notice.showMessage(success, kind: InAppNoticeKind.success);
      return true;
    } on AppFailure catch (error) {
      if (ref.mounted) {
        final latest = state.value ?? current;
        state = AsyncData(
          latest.copyWith(
            items: previousItems,
            markingAll: false,
            actionError: _failureText(locale, error, 'alerts.mark_all_failed'),
          ),
        );
      }
      unread.restore(previousUnread);
      return false;
    } catch (_) {
      if (ref.mounted) {
        final latest = state.value ?? current;
        state = AsyncData(
          latest.copyWith(
            items: previousItems,
            markingAll: false,
            actionError: alertsText(locale, 'alerts.mark_all_failed'),
          ),
        );
      }
      unread.restore(previousUnread);
      return false;
    }
  }

  void clearActionError() {
    if (!ref.mounted) return;
    _mutate((state) => state.copyWith(clearActionError: true));
  }

  void removeItem(String id) {
    if (!ref.mounted) return;
    _mutate(
      (state) => state.copyWith(
        items: state.items.where((item) => item.id != id).toList(),
        pendingReadIds: {...state.pendingReadIds}..remove(id),
      ),
    );
  }

  void _mutate(AlertsInboxState Function(AlertsInboxState) change) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(change(current));
  }

  static List<NotificationItem> _replace(
    List<NotificationItem> items,
    String id,
    NotificationItem replacement,
  ) => [for (final item in items) item.id == id ? replacement : item];

  static String _failureText(
    String locale,
    AppFailure failure,
    String fallbackKey,
  ) {
    final server = failure.message;
    if (server != null && server.isNotEmpty) return server;
    final field = failure.fieldMessage;
    if (field != null && field.isNotEmpty) return field;
    return alertsText(locale, fallbackKey);
  }
}
