import '../../domain/marketplace.dart';
import '../datasources/catalog_source.dart';
import '../models/catalog_dto.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/payload.dart';

class ApiMarketplaceRepository implements MarketplaceRepository {
  const ApiMarketplaceRepository(this.source, this.term);
  final CatalogSource source;
  final String term;
  Future<List<T>> _map<T>(
    Future<Payload> request,
    T Function(Fields) parse,
  ) async {
    try {
      return (await request).rows.map(parse).toList(growable: false);
    } on TypeError {
      throw const AppFailure(FailureKind.invalidResponse);
    }
  }

  @override
  Future<List<Category>> categories() =>
      _map(source.categories.all(), (row) => row.toCategory());
  @override
  Future<List<Listing>> listings(String? category) =>
      _map(source.load(category, term), (row) => row.toListing());
}
