import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/snapshots.dart';
import '../../../../shared/models/batch.dart';
import '../../../../shared/models/payload.dart';
import '../../../../shared/providers/pagination.dart';
import '../../../marketplace/application/controllers/storefront.dart';
import '../../../marketplace/application/providers.dart';
import '../providers/search_providers.dart';
import 'search_controller.dart';

enum SearchKind { all, posts, shops, sellers }

final searchKindProvider = NotifierProvider<SearchKindController, SearchKind>(
  SearchKindController.new,
);

class SearchKindController extends Notifier<SearchKind> {
  @override
  SearchKind build() => SearchKind.all;
  void select(SearchKind kind) => state = kind;
}

Fields searchQuery({
  required String term,
  required SearchKind kind,
  required Map<String, String> filters,
  String? category,
}) {
  final q = term.trim();
  final type = q.isEmpty ? SearchKind.posts : kind;
  return {
    if (type == SearchKind.posts || type == SearchKind.all) ...{
      ...filters,
      'category': ?category,
    },
    if (type == SearchKind.shops)
      for (final key in ['region', 'district', 'township', 'location'])
        key: ?filters[key],
    if (q.isNotEmpty) 'q': q,
    'type': type.name,
  };
}

final queryProvider = Provider(buildQuery);
Fields buildQuery(Ref ref) => searchQuery(
  term: ref.watch(searchTermProvider),
  kind: ref.watch(searchKindProvider),
  category: ref.watch(categoryFilterProvider),
  filters: ref.watch(filtersProvider),
);

final resultsProvider = StreamProvider.autoDispose(
  buildResults,
  retry: (_, _) => null,
);
Stream<Snapshot<Fields>> buildResults(Ref ref) {
  final query = ref.watch(queryProvider);
  final repo = ref.watch(searchRepositoryProvider);
  return cached<Fields>(
    ref,
    'search.${query['type']}',
    () async => (await repo.find(query: {...query, 'page': 1})).object,
    (v) => v as Fields,
    (v) => v,
    variant: jsonEncode(query),
  );
}

List<Fields> rowsOf(Fields data, String key) => (data[key] as List? ?? const [])
    .whereType<Fields>()
    .toList(growable: false);
Batch<Fields> searchBatch(Fields data, String type) => (
  items: rowsOf(data, type == 'all' ? 'posts' : type),
  pages: data['meta']?['last_page'] as int? ?? 1,
);
final nextResultsProvider =
    NotifierProvider.autoDispose<NextResults, PageState<Fields>>(
      NextResults.new,
    );

class NextResults extends Pagination<Fields> {
  @override
  Batch<Fields>? first() {
    final data = ref.watch(resultsProvider).value?.value;
    return data == null
        ? null
        : searchBatch(data, ref.watch(queryProvider)['type']);
  }

  @override
  Future<Batch<Fields>> fetch(int page) async {
    final query = ref.read(queryProvider);
    final response = await ref
        .read(searchRepositoryProvider)
        .find(query: {...query, 'page': page});
    return searchBatch(response.object, query['type']);
  }

  @override
  String id(Fields item) => (item['id'] ?? item['slug']).toString();
}
