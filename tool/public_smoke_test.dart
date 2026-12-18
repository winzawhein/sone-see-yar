import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/features/marketplace/application/providers.dart';

void main() {
  test('Live public catalog loads and filters by slug', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final repository = container.read(marketplaceProvider);
    final categories = await repository.categories();
    expect(categories, isNotEmpty);
    final listings = await repository.listings(null);
    expect(listings.items, isNotEmpty);
    final filtered = await repository.listings(categories.first.slug);
    expect(filtered.items.every((item) => item.title.isNotEmpty), isTrue);
  });
}
