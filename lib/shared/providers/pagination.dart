import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/batch.dart';

typedef PageState<T> = ({
  List<T> extra,
  int page,
  bool busy,
  bool failed,
  bool more,
});

abstract class Pagination<T> extends Notifier<PageState<T>> {
  Batch<T>? first();
  // Keep IDs only for this query. Avoid indexing single-page feeds.
  Set<String>? _seen;
  List<T> _firstItems = const [];
  Future<Batch<T>> fetch(int page);
  String id(T item);
  @override
  PageState<T> build() {
    final initial = first();
    _seen = null;
    _firstItems = initial?.items ?? const [];
    return (
      extra: <T>[],
      page: 1,
      busy: false,
      failed: false,
      more: (initial?.pages ?? 1) > 1,
    );
  }

  Future<void> next() async {
    final before = state;
    if (before.busy || !before.more) return;
    final generation = ref;
    state = (
      extra: before.extra,
      page: before.page,
      busy: true,
      failed: false,
      more: true,
    );
    try {
      final result = await fetch(before.page + 1);
      if (!generation.mounted) return;
      final seen = _seen ??= _firstItems.map(id).toSet();
      // Resolve IDs before mutating the index so a failed page can retry.
      final ids = result.items.map(id).toList(growable: false);
      final additions = [
        for (var i = 0; i < ids.length; i++)
          if (seen.add(ids[i])) result.items[i],
      ];
      if (before.page + 1 >= result.pages) _seen = null;
      state = (
        extra: [...before.extra, ...additions],
        page: before.page + 1,
        busy: false,
        failed: false,
        more: before.page + 1 < result.pages,
      );
    } catch (_) {
      if (generation.mounted) {
        state = (
          extra: before.extra,
          page: before.page,
          busy: false,
          failed: true,
          more: true,
        );
      }
    }
  }
}
