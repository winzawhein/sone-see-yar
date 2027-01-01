import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass_skeleton.dart';
import '../../../search/application/controllers/search_controller.dart';
import '../../application/controllers/storefront.dart';
import '../../application/providers.dart';
import '../../domain/marketplace.dart';
import 'listing_card.dart';

class FeaturedStrip extends ConsumerWidget {
  const FeaturedStrip({super.key, this.searchItems, this.results = false});
  final List<Listing>? searchItems;
  final bool results;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtered =
        ref.watch(categoryFilterProvider) != null ||
        ref.watch(searchTermProvider).isNotEmpty ||
        ref.watch(filtersProvider).isNotEmpty;
    if (filtered && !results) {
      return const SizedBox.shrink();
    }
    final matches = filtered && searchItems == null
        ? ref
                  .watch(listingsProvider)
                  .value
                  ?.value
                  .items
                  .map((e) => e.id)
                  .toSet() ??
              <String>{}
        : null;
    final feed = searchItems != null ? null : ref.watch(featuredProvider);
    final items =
        searchItems ??
        feed?.value
            ?.map((e) => e.listing)
            .whereType<Listing>()
            .where((item) => matches == null || matches.contains(item.id))
            .toList(growable: false) ??
        const <Listing>[];
    if (items.isEmpty) {
      if (feed?.isLoading == true) {
        return const Padding(
          padding: EdgeInsets.all(16),
          child: GlassSkeleton(height: 140, columns: 2, rows: 1),
        );
      }
      return const SizedBox.shrink();
    }
    final palette = AppPalette.of(context);
    final width = (MediaQuery.sizeOf(context).width * .44).clamp(148.0, 210.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: palette.isDark
                      ? const Color(0x33ffbe49)
                      : const Color(0xffffedc4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  LucideIcons.sparkles,
                  size: 17,
                  color: palette.isDark
                      ? const Color(0xffffd77a)
                      : const Color(0xff985100),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  context.tr('Featured listings', 'အထူးကြော်ငြာများ'),
                  style: TextStyle(
                    color: palette.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    letterSpacing: -.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: width * .8 + listingCaptionHeight(context),
          child: ListView.separated(
            key: const PageStorageKey('featured-strip'),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (_, i) => SizedBox(
              width: width,
              child: ListingCard(items[i], origin: 'spotlight-$i'),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
