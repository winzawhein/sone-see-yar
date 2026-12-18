import '../entities/catalog.dart';

abstract interface class MarketplaceRepository {
  Future<List<Category>> categories();
  Future<List<Listing>> listings(String? category);
}
