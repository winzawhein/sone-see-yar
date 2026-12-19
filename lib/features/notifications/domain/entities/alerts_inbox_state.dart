import '../../../../shared/models/paged_state.dart';
import 'notification_item.dart';

class AlertsInboxState extends PagedState<NotificationItem> {
  const AlertsInboxState({
    super.items,
    super.meta,
    super.loadingFirstPage,
    super.loadingMore,
    super.error,
    super.loadMoreError,
    super.disabled,
    this.pendingReadIds = const {},
    this.markingAll = false,
    this.actionError,
    this.refreshError,
  });

  final Set<String> pendingReadIds;
  final bool markingAll;
  final String? actionError;
  final Object? refreshError;

  @override
  AlertsInboxState copyWith({
    List<NotificationItem>? items,
    PaginationMeta? meta,
    bool? loadingFirstPage,
    bool? loadingMore,
    Object? error,
    bool clearError = false,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
    bool? disabled,
    Set<String>? pendingReadIds,
    bool? markingAll,
    String? actionError,
    bool clearActionError = false,
    Object? refreshError,
    bool clearRefreshError = false,
  }) => AlertsInboxState(
    items: items ?? this.items,
    meta: meta ?? this.meta,
    loadingFirstPage: loadingFirstPage ?? this.loadingFirstPage,
    loadingMore: loadingMore ?? this.loadingMore,
    error: clearError ? null : (error ?? this.error),
    loadMoreError: clearLoadMoreError
        ? null
        : (loadMoreError ?? this.loadMoreError),
    disabled: disabled ?? this.disabled,
    pendingReadIds: pendingReadIds ?? this.pendingReadIds,
    markingAll: markingAll ?? this.markingAll,
    actionError: clearActionError ? null : (actionError ?? this.actionError),
    refreshError: clearRefreshError
        ? null
        : (refreshError ?? this.refreshError),
  );
}
