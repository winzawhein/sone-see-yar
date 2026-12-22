import 'package:sone_see_yar/app/theme/app_colors.dart';
import 'package:sone_see_yar/shared/widgets/glass_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:sone_see_yar/l10n/strings.dart';

import '../../application/controllers/storefront.dart';
import '../../application/providers.dart';

import 'package:sone_see_yar/shared/widgets/action_bar.dart';
import 'package:sone_see_yar/shared/widgets/page_footer.dart';

import '../widgets/listing_card.dart';
import '../widgets/stage.dart';
import '../widgets/featured_strip.dart';
import '../widgets/store_filters.dart';

class MarketplacePage extends ConsumerWidget {
  const MarketplacePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    backgroundColor: AppPalette.of(context).bg,
    extendBody: true,
    bottomNavigationBar: const ActionBar(),
    body: SafeArea(
      bottom: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(.85, .13),
            radius: .82,
            colors: AppPalette.of(context).isDark
                ? const [Color(0xff222440), Color(0xff0e1626)]
                : const [Color(0xffe2dffd), Color(0xfff3f7ff)],
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-.85, -.09),
              radius: .83,
              colors: AppPalette.of(context).isDark
                  ? const [Color(0x2988cffc), Color(0x0088cffc)]
                  : const [Color(0x5288cffc), Color(0x0088cffc)],
            ),
          ),
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(featuredProvider);
              await refreshCatalog(ref);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: const [
                SliverToBoxAdapter(child: Stage()),
                SliverToBoxAdapter(child: CategoryStrip()),
                SliverToBoxAdapter(child: FeaturedStrip()),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 124),
                  sliver: ListingFeed(),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class ListingFeed extends ConsumerWidget {
  const ListingFeed({super.key, this.results = false});
  final bool results;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(moreListingsProvider);
    final width = MediaQuery.sizeOf(context).width;
    final layout = SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      mainAxisExtent: ((width - 44) / 2) / 1.03 + listingCaptionHeight(context),
      crossAxisSpacing: 12,
      mainAxisSpacing: 18,
    );
    return SliverMainAxisGroup(
      slivers: [
        if (!results)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      context.tr('Latest listings', 'အသစ်တင်ထားသည်များ'),
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.6,
                        color: AppPalette.of(context).ink,
                        height: 1.7,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: tap(() {
                      resetSearch(ref);
                      context.push('/results');
                    }),
                    child: Row(
                      children: [
                        Text(
                          context.tr('View all', 'အားလုံးကြည့်ရန်'),
                          style: TextStyle(
                            color: AppPalette.of(context).brand,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Icon(
                          LucideIcons.chevronRight,
                          size: 17,
                          color: AppPalette.of(context).brand,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ref
            .watch(listingsProvider)
            .when(
              loading: () => const SliverToBoxAdapter(
                child: GlassSkeleton(height: 155, columns: 2, rows: 2),
              ),
              error: (_, _) => SliverToBoxAdapter(
                child: RetryPanel(
                  () => ref.invalidate(listingsProvider),
                  label: context.tr(
                    'Couldn’t load listings. Retry',
                    'ပြန်လည်ကြိုးစားရန်',
                  ),
                ),
              ),
              data: (result) => SliverMainAxisGroup(
                slivers: [
                  if (result.saved && !result.refreshing)
                    SliverToBoxAdapter(
                      child: RetryPanel(
                        () => ref.invalidate(listingsProvider),
                        saved: true,
                      ),
                    ),
                  if (result.value.items.isEmpty)
                    SliverToBoxAdapter(
                      child: Center(
                        child: Text(
                          context.tr('No listings found', 'ကြော်ငြာ မတွေ့ပါ'),
                        ),
                      ),
                    ),
                  SliverGrid.builder(
                    gridDelegate: layout,
                    itemCount: result.value.items.length + page.extra.length,
                    itemBuilder: (_, i) => ListingCard(
                      i < result.value.items.length
                          ? result.value.items[i]
                          : page.extra[i - result.value.items.length],
                      origin: 'grid-$i',
                    ),
                  ),
                  if (page.more && !result.saved)
                    SliverPageFooter(
                      busy: page.busy,
                      failed: page.failed,
                      next: ref.read(moreListingsProvider.notifier).next,
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: BackButton(onPressed: tap(() => context.pop())),
      title: Text(context.tr('Latest listings', 'အသစ်တင်ထားသည်များ')),
    ),
    body: const CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.all(16),
          sliver: ListingFeed(results: true),
        ),
      ],
    ),
  );
}
