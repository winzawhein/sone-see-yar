import 'package:sone_see_yar/shared/models/batch.dart';
import 'package:sone_see_yar/shared/providers/pagination.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

import '../../data/models/catalog_dto.dart';
import '../../../search/application/controllers/search_controller.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../categories/application/providers/categories_providers.dart';
import '../../../search/application/providers/search_providers.dart';
import '../../data/datasources/catalog_source.dart';
import '../../data/repositories/api_marketplace_repository.dart';
import '../../domain/marketplace.dart';
import '../../domain/usecases/browse_catalog.dart';
import '../controllers/catalog_controller.dart';
import '../controllers/storefront.dart';

final categoryFilterProvider = NotifierProvider<CategoryFilter, String?>(
  CategoryFilter.new,
);
final marketplaceProvider = Provider<MarketplaceRepository>(
  (ref) => ApiMarketplaceRepository(
    CatalogSource(
      ref.watch(categoriesRepositoryProvider),
      ref.watch(searchRepositoryProvider),
    ),
    '',
  ),
);
final browseProvider = Provider(
  (ref) => BrowseCatalog(ref.watch(marketplaceProvider)),
);

final categoriesProvider = StreamProvider.autoDispose(
  (ref) => cached<List<Category>>(
    ref,
    'categories',
    ref.watch(browseProvider).categories,
    (raw) => (raw as List).cast<Fields>().map((e) => e.toCategory()).toList(),
    (items) => [
      for (final c in items) {'name': c.name, 'slug': c.slug},
    ],
  ),
  retry: (_, _) => null,
);
final filteredBrowseProvider = Provider(buildFilteredBrowse);

BrowseCatalog buildFilteredBrowse(Ref ref) {
  final term = ref.watch(searchTermProvider);
  final filters = ref.watch(filtersProvider);
  if (term.isEmpty && filters.isEmpty) return ref.watch(browseProvider);
  return BrowseCatalog(
    ApiMarketplaceRepository(
      CatalogSource(
        ref.watch(categoriesRepositoryProvider),
        ref.watch(searchRepositoryProvider),
        filters,
      ),
      term,
    ),
  );
}

final listingsProvider = StreamProvider.autoDispose(
  buildListings,
  retry: (_, _) => null,
);

Stream<Snapshot<Batch<Listing>>> buildListings(Ref ref) {
  final category = ref.watch(categoryFilterProvider);
  final browse = ref.watch(filteredBrowseProvider);
  final term = ref.watch(searchTermProvider);
  return cached<Batch<Listing>>(
    ref,
    term.isEmpty && category == null && ref.watch(filtersProvider).isEmpty
        ? 'home'
        : 'filtered',
    () => browse(category),
    (raw) => (
      items: ((raw as Fields)['items'] as List)
          .cast<Fields>()
          .map((e) => e.toListing())
          .toList(),
      pages: raw['pages'] as int,
    ),
    (items) => {
      'pages': items.pages,
      'items': [
        for (final i in items.items)
          {
            'id': i.id,
            'title': i.title,
            'price_display': i.price,
            'cover_image': {'thumb': i.image},
            'location': {'label': i.location},
          },
      ],
    },
    variant: '$category|$term|${ref.watch(filtersProvider)}',
  );
}

Future<void> refreshCatalog(WidgetRef ref) async {
  ref.invalidate(categoriesProvider);
  ref.invalidate(listingsProvider);
  await Future.wait([
    ref.read(categoriesProvider.future).ignoreErrors(),
    ref.read(listingsProvider.future).ignoreErrors(),
  ]);
}

extension on Future<Object?> {
  Future<void> ignoreErrors() async {
    await AsyncValue.guard(() => this);
  }
}

final moreListingsProvider =
    NotifierProvider.autoDispose<MoreListings, PageState<Listing>>(
      MoreListings.new,
    );

class MoreListings extends Pagination<Listing> {
  @override
  Batch<Listing>? first() => ref.watch(listingsProvider).value?.value;
  @override
  Future<Batch<Listing>> fetch(int page) => ref.read(filteredBrowseProvider)(
    ref.read(categoryFilterProvider),
    page: page,
  );
  @override
  String id(Listing item) => item.id;
}
