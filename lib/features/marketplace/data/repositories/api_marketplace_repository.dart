import 'package:sone_see_yar/shared/models/batch.dart';

import '../../domain/marketplace.dart';
import '../datasources/catalog_source.dart';
import '../models/catalog_dto.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/payload.dart';

class ApiMarketplaceRepository implements MarketplaceRepository {
  const ApiMarketplaceRepository(this.source, this.term);
  final CatalogSource source;
  final String term;
  List<T> _map<T>(Payload request, T Function(Fields) parse) {
    try {
      return request.rows.map(parse).toList(growable: false);
    } on TypeError {
      throw const AppFailure(FailureKind.invalidResponse);
    }
  }

  @override
  Future<List<Category>> categories() async =>
      _map(await source.categories.all(), (row) => row.toCategory());
  @override
  Future<Batch<Listing>> listings(String? category, {int page = 1}) async {
    final response = await source.load(category, term, page);
    return (
      items: _map(response, (row) => row.toListing()),
      pages: response.meta['last_page'] as int? ?? 1,
    );
  }
}
