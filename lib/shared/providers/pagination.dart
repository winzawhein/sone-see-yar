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
  Batch<T>? _initial;
  Future<Batch<T>> fetch(int page);
  String id(T item);
  @override
  PageState<T> build() => (
    extra: <T>[],
    page: 1,
    busy: false,
    failed: false,
    more: ((_initial = first())?.pages ?? 1) > 1,
  );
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
      final seen = {
        for (final row in [...?_initial?.items, ...before.extra]) id(row),
      };
      final additions = result.items.where((e) => seen.add(id(e)));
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
