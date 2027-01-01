import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/taps.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/models/payload.dart';
import '../../../../shared/widgets/action_bar.dart';
import '../../../../shared/widgets/glass_skeleton.dart';
import '../../../../shared/widgets/page_footer.dart';
import '../../../marketplace/data/models/catalog_dto.dart';
import '../../../marketplace/presentation/widgets/featured_strip.dart';
import '../../../marketplace/presentation/widgets/listing_card.dart';
import '../../application/controllers/unified_search.dart';

String _label(BuildContext c, SearchKind kind) => switch (kind) {
  SearchKind.all => c.tr('All', 'အားလုံး', '全部'),
  SearchKind.posts => c.tr('Posts', 'ကြော်ငြာများ', '帖子'),
  SearchKind.shops => c.tr('Shops', 'ဆိုင်များ', '店铺'),
  SearchKind.sellers => c.tr('Sellers', 'ရောင်းသူများ', '卖家'),
};

class SearchTabs extends ConsumerWidget {
  const SearchTabs({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = ref.watch(searchKindProvider);
    final counts = ref.watch(
      resultsProvider.select((s) => s.value?.value['counts']),
    );
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          for (final k in SearchKind.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: ChoiceChip(
                selected: k == kind,
                showCheckmark: false,
                label: Text(
                  [
                    _label(context, k),
                    if (counts?[k.name] != null) counts[k.name],
                  ].join(' '),
                ),
                onSelected: (_) => tap(() {
                  FocusScope.of(context).unfocus();
                  ref.read(searchKindProvider.notifier).select(k);
                })(),
              ),
            ),
        ],
      ),
    );
  }
}

class ResultSections extends ConsumerWidget {
  const ResultSections({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(nextResultsProvider);
    final type = ref.watch(queryProvider)['type'];
    final posts = type == 'all' || type == 'posts';
    return ref
        .watch(resultsProvider)
        .when(
          skipLoadingOnReload: false,
          loading: () => const SliverToBoxAdapter(
            child: GlassSkeleton(height: 150, columns: 2, rows: 2),
          ),
          error: (e, _) => SliverToBoxAdapter(
            child: RetryPanel(() => ref.invalidate(resultsProvider), error: e),
          ),
          data: (result) {
            final data = result.value;
            final first = searchBatch(data, type).items;
            final count = first.length + page.extra.length;
            Fields rowAt(int i) =>
                i < first.length ? first[i] : page.extra[i - first.length];
            final featured = rowsOf(data, 'featured');
            final groups = [
              for (final k in [SearchKind.shops, SearchKind.sellers])
                if (type == 'all' && rowsOf(data, k.name).isNotEmpty) k,
            ];
            return SliverMainAxisGroup(
              slivers: [
                if (result.saved && !result.refreshing)
                  SliverToBoxAdapter(
                    child: RetryPanel(
                      () => ref.invalidate(resultsProvider),
                      saved: true,
                    ),
                  ),
                for (final k in groups) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _label(context, k),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          TextButton(
                            onPressed: tap(
                              () => ref
                                  .read(searchKindProvider.notifier)
                                  .select(k),
                            ),
                            child: Text(
                              context.tr('View all', 'အားလုံးကြည့်ရန်', '查看全部'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverList.list(
                    children: [
                      for (final entry in rowsOf(data, k.name).take(3))
                        _ProfileResult(entry, k.name),
                    ],
                  ),
                ],
                if (posts && featured.isNotEmpty)
                  SliverToBoxAdapter(
                    child: FeaturedStrip(
                      results: true,
                      searchItems: featured.map((r) => r.toListing()).toList(),
                    ),
                  ),
                if (count == 0 &&
                    groups.isEmpty &&
                    (!posts || featured.isEmpty))
                  SliverToBoxAdapter(
                    child: Center(
                      child: Text(
                        context.tr('No results found', 'ရှာမတွေ့ပါ', '没有结果'),
                      ),
                    ),
                  ),
                if (posts)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisExtent:
                            ((MediaQuery.sizeOf(context).width - 44) / 2) /
                                1.03 +
                            listingCaptionHeight(context),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 18,
                      ),
                      itemCount: count,
                      itemBuilder: (_, i) => ListingCard(
                        rowAt(i).toListing(),
                        origin: 'search-$i',
                      ),
                    ),
                  )
                else
                  SliverList.builder(
                    itemCount: count,
                    itemBuilder: (_, i) => _ProfileResult(rowAt(i), type),
                  ),
                if (page.more && !result.saved)
                  SliverPageFooter(
                    busy: page.busy,
                    failed: page.failed,
                    next: ref.read(nextResultsProvider.notifier).next,
                  ),
              ],
            );
          },
        );
  }
}

class _ProfileResult extends StatelessWidget {
  const _ProfileResult(this.item, this.type);
  final Fields item;
  final String type;
  @override
  Widget build(BuildContext context) {
    final shop = type == 'shops';
    final id = item[shop ? 'slug' : 'id']?.toString();
    final place = item['location'];
    final subtitle = [
      if (place is Fields) place['label'],
      if (item['active_listings_count'] != null)
        '${item["active_listings_count"]} ${context.tr("posts", "ကြော်ငြာ", "帖子")}',
    ].nonNulls.join(' · ');
    return ListTile(
      leading: CircleAvatar(
        child: Icon(shop ? Icons.storefront_outlined : Icons.person_outline),
      ),
      title: Text(
        item['name'] ?? '—',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: subtitle.isEmpty
          ? null
          : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right),
      onTap: id == null || id.isEmpty
          ? null
          : tap(() => context.push('/$type/${Uri.encodeComponent(id)}')),
    );
  }
}
