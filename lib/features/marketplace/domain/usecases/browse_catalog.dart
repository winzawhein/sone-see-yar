import 'package:sone_see_yar/shared/models/batch.dart';

import '../marketplace.dart';

class BrowseCatalog {
  const BrowseCatalog(this.repository);
  final MarketplaceRepository repository;
  Future<Batch<Listing>> call(String? slug, {int page = 1}) =>
      repository.listings(slug, page: page);
  Future<List<Category>> categories() => repository.categories();
}
