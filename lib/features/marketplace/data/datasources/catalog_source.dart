import '../../../categories/domain/repositories/categories_repository.dart';
import '../../../search/domain/repositories/search_repository.dart';
import '../../../../shared/models/payload.dart';

class CatalogSource {
  const CatalogSource(this.categories, this.search);
  final CategoriesRepository categories;
  final SearchRepository search;
  Future<Payload> load(String? category, String term) => search.find(
    query: {
      'category': ?category,
      if (term.trim().isNotEmpty) 'q': term.trim(),
    },
  );
}
