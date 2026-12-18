import 'package:sone_see_yar/shared/models/batch.dart';

import '../entities/catalog.dart';

abstract interface class MarketplaceRepository {
  Future<List<Category>> categories();
  Future<Batch<Listing>> listings(String? category, {int page = 1});
}
