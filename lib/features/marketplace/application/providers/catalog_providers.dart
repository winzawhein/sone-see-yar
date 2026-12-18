import '../../../search/application/controllers/search_controller.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../categories/application/providers/categories_providers.dart';
import '../../../search/application/providers/search_providers.dart';
import '../../data/datasources/catalog_source.dart';
import '../../data/repositories/api_marketplace_repository.dart';
import '../../domain/marketplace.dart';
import '../../domain/usecases/browse_catalog.dart';
import '../controllers/catalog_controller.dart';

final categoryFilterProvider = NotifierProvider<CategoryFilter, String?>(
  CategoryFilter.new,
);
final marketplaceProvider = Provider<MarketplaceRepository>(
  (ref) => ApiMarketplaceRepository(
    CatalogSource(
      ref.watch(categoriesRepositoryProvider),
      ref.watch(searchRepositoryProvider),
    ),
    ref.watch(searchTermProvider),
  ),
);
final browseProvider = Provider(
  (ref) => BrowseCatalog(ref.watch(marketplaceProvider)),
);
final categoriesProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(browseProvider).categories(),
  retry: (_, _) => null,
);
final listingsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(browseProvider)(ref.watch(categoryFilterProvider)),
  retry: (_, _) => null,
);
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
