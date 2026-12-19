import '../../shared/models/payload.dart';

class PaginationMeta {
  const PaginationMeta({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
  });

  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  bool get hasMore => currentPage < lastPage;

  static PaginationMeta fromMap(Fields raw) => PaginationMeta(
    currentPage: _int(raw['current_page']) ?? 1,
    perPage: _int(raw['per_page']) ?? 20,
    total: _int(raw['total']) ?? 0,
    lastPage: _int(raw['last_page']) ?? 1,
  );

  static int? _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}

class PagedResult<T> {
  const PagedResult({required this.items, required this.meta});
  final List<T> items;
  final PaginationMeta meta;
}

class PagedState<T> {
  const PagedState({
    this.items = const [],
    this.meta,
    this.loadingFirstPage = false,
    this.loadingMore = false,
    this.error,
    this.loadMoreError,
    this.disabled = false,
  });

  final List<T> items;
  final PaginationMeta? meta;
  final bool loadingFirstPage;
  final bool loadingMore;
  final Object? error;
  final Object? loadMoreError;
  final bool disabled;

  bool get hasMore => meta?.hasMore ?? false;
  bool get isEmpty => !loadingFirstPage && error == null && items.isEmpty;

  PagedState<T> copyWith({
    List<T>? items,
    PaginationMeta? meta,
    bool? loadingFirstPage,
    bool? loadingMore,
    Object? error,
    bool clearError = false,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
    bool? disabled,
  }) => PagedState<T>(
    items: items ?? this.items,
    meta: meta ?? this.meta,
    loadingFirstPage: loadingFirstPage ?? this.loadingFirstPage,
    loadingMore: loadingMore ?? this.loadingMore,
    error: clearError ? null : (error ?? this.error),
    loadMoreError: clearLoadMoreError
        ? null
        : (loadMoreError ?? this.loadMoreError),
    disabled: disabled ?? this.disabled,
  );
}
