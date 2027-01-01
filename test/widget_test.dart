import 'package:sone_see_yar/features/search/application/providers/search_providers.dart';
import 'package:sone_see_yar/features/search/domain/repositories/search_repository.dart';
import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sone_see_yar/features/marketplace/presentation/widgets/stage.dart'
    show BrandHeader;
import 'package:sone_see_yar/shared/models/batch.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/app/app.dart';
import 'package:sone_see_yar/features/marketplace/application/providers.dart';
import 'package:sone_see_yar/features/marketplace/domain/marketplace.dart';
import 'package:sone_see_yar/features/pages/domain/entities/static_page.dart';
import 'package:sone_see_yar/features/system/application/controllers/system_controller.dart';

class FakeSearch implements SearchRepository {
  @override
  Future<Payload> find({Fields query = const {}}) async => Payload({
    'posts': [
      if (query['category'] == null)
        <String, dynamic>{'id': '1', 'title': 'Phone'},
    ],
  });
}

class FakeMarket implements MarketplaceRepository {
  bool fail = true;
  @override
  Future<List<Category>> categories() async => [
    (slug: 'vehicles', name: 'Vehicles'),
  ];
  @override
  Future<Batch<Listing>> listings(String? category, {int page = 1}) async {
    if (fail) {
      fail = false;
      throw Exception();
    }
    return (
      pages: 2,
      items: category == 'vehicles'
          ? <Listing>[]
          : <Listing>[
              (
                id: page.toString(),
                title: page == 1 ? 'Phone' : 'Tablet',
                price: '100 MMK',
                image: null,
                location: null,
              ),
            ],
    );
  }
}

void main() {
  testWidgets('Home brand and default country follow the selected language', (
    tester,
  ) async {
    for (final code in ['en', 'my', 'zh']) {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: Locale(code),
            supportedLocales: const [Locale('en'), Locale('my'), Locale('zh')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const Scaffold(body: BrandHeader()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(code == 'my' ? 'ဆုံဆည်းရာ' : 'Sone See Yar'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(Flexible),
          matching: find.text(code == 'my' ? 'မြန်မာ' : 'Myanmar'),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('retry restores feed and category selection filters listings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 1480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketplaceProvider.overrideWithValue(FakeMarket()),
          searchRepositoryProvider.overrideWithValue(FakeSearch()),
          appConfigProvider.overrideWith((ref) async => const AppConfig()),
        ],
        child: const SoneSeeYarApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Couldn’t load listings. Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Phone'), findsOneWidget);
    expect(find.text('Load more'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Tablet'), findsOneWidget);
    await tester.tap(find.text('Vehicles'));
    await tester.pumpAndSettle();
    expect(find.text('No results found'), findsOneWidget);
    final chip = find.widgetWithText(ChoiceChip, 'Vehicles');
    expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pumpAndSettle();
    expect(find.text('Phone'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceChip), findsNothing);
    await tester.tap(find.text('View all'));
    await tester.pumpAndSettle();
    expect(find.text('Phone'), findsOneWidget);
  });

  testWidgets('home brand name follows locale', (tester) async {
    tester.view.physicalSize = const Size(412, 240);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final (locale, expected) in [
      ('en', 'Sone See Yar'),
      ('my', 'ဆုံဆည်းရာ'),
      ('zh', 'Sone See Yar'),
    ]) {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: Locale(locale),
            supportedLocales: const [Locale('en'), Locale('my'), Locale('zh')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(width: 400, child: BrandHeader()),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(expected), findsOneWidget);
    }
  });
}
