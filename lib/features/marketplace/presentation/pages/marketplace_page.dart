import '../../../search/presentation/widgets/listing_search.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers.dart';
import '../widgets/listing_card.dart';

import 'package:go_router/go_router.dart';

import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass_background.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../app/router/route_names.dart';

class MarketplacePage extends ConsumerWidget {
  const MarketplacePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(categoryFilterProvider);
    Widget chip(String label, String? slug) => ChoiceChip(
      label: Text(label),
      selected: slug == selected,
      onSelected: (_) => ref.read(categoryFilterProvider.notifier).select(slug),
    );
    return Scaffold(
      body: GlassBackground(
        child: RefreshIndicator(
          onRefresh: () => refreshCatalog(ref),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(18),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Sone See Yar', style: AppTypography.brand),
                  ),
                  IconButton(
                    tooltip: context.tr('Menu', 'မီနူး'),
                    onPressed: () => context.push(Routes.menu),
                    icon: const Icon(Icons.menu_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const ListingSearch(),
              const SizedBox(height: 16),
              ref
                  .watch(categoriesProvider)
                  .when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => TextButton(
                      onPressed: () => ref.invalidate(categoriesProvider),
                      child: Text(
                        context.tr(
                          'Retry categories',
                          'အမျိုးအစားများ ပြန်ရယူရန်',
                        ),
                      ),
                    ),
                    data: (items) => SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 8,
                        children: [
                          chip(context.tr('All', 'အားလုံး'), null),
                          for (final c in items) chip(c.name, c.slug),
                        ],
                      ),
                    ),
                  ),
              const SizedBox(height: 20),
              Text(
                context.tr('Latest listings', 'နောက်ဆုံးကြော်ငြာများ'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              ref
                  .watch(listingsProvider)
                  .when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => TextButton(
                      onPressed: () => ref.invalidate(listingsProvider),
                      child: Text(
                        context.tr(
                          'Couldn’t load listings. Retry',
                          'ပြန်လည်ကြိုးစားရန်',
                        ),
                      ),
                    ),
                    data: (items) => items.isEmpty
                        ? Center(
                            child: Text(
                              context.tr(
                                'No listings found',
                                'ကြော်ငြာ မတွေ့ပါ',
                              ),
                            ),
                          )
                        : Column(
                            children: [
                              for (final item in items) ListingCard(item),
                            ],
                          ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
