import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/app/app.dart';
import 'package:sone_see_yar/features/marketplace/application/providers.dart';
import 'package:sone_see_yar/features/marketplace/domain/marketplace.dart';

class FakeMarket implements MarketplaceRepository {
  bool fail = true;
  @override
  Future<List<Category>> categories() async => [
    (slug: 'vehicles', name: 'Vehicles'),
  ];
  @override
  Future<List<Listing>> listings(String? category) async {
    if (fail) {
      fail = false;
      throw Exception();
    }
    return category == 'vehicles'
        ? []
        : [(title: 'Phone', price: '100 MMK', image: null, location: null)];
  }
}

void main() {
  testWidgets('retry restores feed and category selection filters listings', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [marketplaceProvider.overrideWithValue(FakeMarket())],
        child: const SoneSeeYarApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    expect(find.text('Phone'), findsOneWidget);
    await tester.tap(find.text('Vehicles'));
    await tester.pumpAndSettle();
    expect(find.text('No listings found'), findsOneWidget);
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('Phone'), findsOneWidget);
  });
}
