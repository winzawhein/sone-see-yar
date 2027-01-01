import 'package:sone_see_yar/shared/widgets/thumbnail_size.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/taps.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../domain/entities/my_listing.dart';

/// A confirmed purchase from My Listings → Purchased. There is nothing to
/// manage here, so the card opens the public listing like the web profile.
class PurchasedListingCard extends StatelessWidget {
  const PurchasedListingCard({super.key, required this.item, this.onTap});

  final PurchasedListing item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final meta = [
      if (item.categoryName != null && item.categoryName!.isNotEmpty)
        context.trTerm(item.categoryName!),
      if (item.locationLabel != null && item.locationLabel!.isNotEmpty)
        item.locationLabel!,
    ].join(' · ');
    final image = item.coverThumb == null
        ? Container(
            color: palette.isDark
                ? const Color(0xff24344d)
                : const Color(0xffe7efff),
            alignment: Alignment.center,
            child: Icon(
              LucideIcons.image,
              size: 30,
              color: palette.muted.withValues(alpha: 0.6),
            ),
          )
        : CachedNetworkImage(
            memCacheWidth: thumbnailWidth(
              context,
              MediaQuery.sizeOf(context).width / 2,
            ),
            imageUrl: item.coverThumb!,
            fit: BoxFit.cover,
            errorListener: (_) {},
            errorWidget: (_, _, _) => Container(
              color: palette.isDark
                  ? const Color(0xff24344d)
                  : const Color(0xffe7efff),
              alignment: Alignment.center,
              child: Icon(LucideIcons.image, color: palette.muted),
            ),
          );
    return Semantics(
      button: onTap != null,
      label: item.title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null ? null : tap(onTap!),
        child: GlassPanel(
          radius: 20,
          blur: 18,
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: image,
                    ),
                    if (item.isSold)
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xcc111c34),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            context.tr('Purchased', 'ဝယ်ထားသည်'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
              if (item.priceText.isNotEmpty)
                Text(
                  item.priceText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.brand,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              const SizedBox(height: 3),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: palette.muted, fontSize: 11.5),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class PurchasedListingsGrid extends StatelessWidget {
  const PurchasedListingsGrid({
    super.key,
    required this.items,
    this.padding = EdgeInsets.zero,
  });

  final List<PurchasedListing> items;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - padding.horizontal;
        final columns = width < 290 ? 1 : 2;
        final cardWidth = (width - (columns - 1) * 12) / columns;
        final scale = MediaQuery.textScalerOf(context);
        final caption =
            scale.scale(15.5) * 1.5 +
            scale.scale(13.5) * 2.7 +
            scale.scale(11.5) * 1.6;
        return GridView.builder(
          padding: padding,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: (cardWidth - 20) / 1.1 + 40 + caption,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return PurchasedListingCard(
              item: item,
              onTap: () => GoRouter.of(context).push('/listings/${item.id}'),
            );
          },
        );
      },
    );
  }
}
