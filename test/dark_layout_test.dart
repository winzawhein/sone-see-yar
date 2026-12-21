import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/app/theme/app_colors.dart';
import 'package:sone_see_yar/app/theme/app_theme.dart';
import 'package:sone_see_yar/features/favorites/presentation/widgets/favorite_card.dart';
import 'package:sone_see_yar/features/my_listings/domain/entities/my_listing.dart';
import 'package:sone_see_yar/shared/widgets/frost.dart';

void main() {
  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('Favorites fits a narrow dark screen at scale $scale', (
      tester,
    ) async {
      final item = FavoriteItem.fromJson({
        'is_available': true,
        'listing': {
          'id': '1',
          'title': 'Panasonic Refrigerator 2 Door',
          'price_display': '650,000 MMK',
          'category': {'name': 'Home & Furniture'},
          'location': {'label': 'Sanchaung, Yangon'},
        },
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: appDarkTheme,
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: SizedBox(
                width: 320,
                child: FavoritesGrid(
                  items: [item],
                  shrinkWrap: true,
                  onRemove: (_) async {},
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final card = tester.getRect(find.byType(FavoriteCard));
      expect(
        tester.getRect(find.textContaining('Sanchaung')).bottom,
        lessThan(card.bottom),
      );
    });
  }
  testWidgets('Dark form labels, hints and glass use the dark palette', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appDarkTheme,
        home: const Scaffold(
          body: FormLabel(
            'Township',
            child: TextField(
              decoration: InputDecoration(hintText: 'Search township'),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.widget<Text>(find.text('Township')).style?.color,
      AppPalette.dark.ink,
    );
    expect(
      tester.widget<Frost>(find.byType(Frost)).colors,
      AppPalette.dark.ice,
    );
    expect(
      Theme.of(tester.element(find.byType(TextField)))
          .inputDecorationTheme
          .hintStyle
          ?.color,
      AppPalette.dark.muted,
    );
  });
}
