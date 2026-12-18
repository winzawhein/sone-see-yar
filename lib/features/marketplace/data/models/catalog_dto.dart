import '../../../../shared/models/payload.dart';
import '../../domain/entities/catalog.dart';

extension CatalogDto on Fields {
  Category toCategory() =>
      (slug: this['slug'] as String, name: this['name'] as String);
  Listing toListing() => (
    id: this["id"].toString(),
    title: this['title'] as String,
    price: this['price_display'] as String? ?? '—',
    image: this['cover_image']?['thumb'] as String?,
    location: this['location']?['label'] as String?,
  );
}
