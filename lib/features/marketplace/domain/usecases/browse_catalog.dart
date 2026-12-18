import '../marketplace.dart';

class BrowseCatalog {
  const BrowseCatalog(this.repository);
  final MarketplaceRepository repository;
  Future<List<Listing>> call(String? slug) => repository.listings(slug);
  Future<List<Category>> categories() => repository.categories();
}
