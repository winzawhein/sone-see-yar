import 'package:sone_see_yar/shared/widgets/thumbnail_size.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/taps.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../my_listings/domain/entities/my_listing.dart';

class FavoriteCard extends StatelessWidget {
  const FavoriteCard({
    super.key,
    required this.item,
    required this.onRemove,
    this.onTap,
  });

  final FavoriteItem item;
  final VoidCallback onRemove;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final listing = item.listing;
    final available = item.isAvailable;
    final priceText = listing.priceDisplay?.isNotEmpty == true
        ? listing.priceDisplay!
        : listing.priceTypeLabel ?? '';
    final meta = [
      if (listing.categoryName != null && listing.categoryName!.isNotEmpty)
        context.trTerm(listing.categoryName!),
      if (listing.locationLabel != null && listing.locationLabel!.isNotEmpty)
        listing.locationLabel!,
    ].join(' · ');
    Widget image = listing.coverThumb == null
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
            imageUrl: listing.coverThumb!,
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
    if (!available) {
      image = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.2126,
          0.7152,
          0.0722,
          0,
          0,
          0.2126,
          0.7152,
          0.0722,
          0,
          0,
          0.2126,
          0.7152,
          0.0722,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
        ]),
        child: image,
      );
    }
    return Semantics(
      button: available && onTap != null,
      label: listing.title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: available && onTap != null ? tap(onTap!) : null,
        child: Opacity(
          opacity: available ? 1 : 0.62,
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
                      if (!available)
                        Positioned(
                          left: 8,
                          top: 8,
                          right: 8,
                          child: Align(
                            alignment: Alignment.topLeft,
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
                                context.tr(
                                  'No longer available',
                                  'မရရှိတော့ပါ',
                                ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        right: 6,
                        bottom: 6,
                        child: Semantics(
                          container: true,
                          button: true,
                          label: context.tr(
                            'Remove from favorites',
                            'အကြိုက်ဆုံးမှ ဖယ်ရှားရန်',
                          ),
                          child: GestureDetector(
                            onTap: tap(onRemove),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: palette.isDark
                                    ? const Color(0xcc1b263a)
                                    : const Color(0xd9ffffff),
                                border: Border.all(color: palette.rim),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x26233d75),
                                    blurRadius: 8,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Icon(
                                LucideIcons.heart,
                                size: 17,
                                color: palette.brand,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 9),
                if (priceText.isNotEmpty)
                  Text(
                    priceText,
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
                  listing.title,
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
      ),
    );
  }
}

class FavoritesGrid extends StatelessWidget {
  const FavoritesGrid({
    super.key,
    required this.items,
    required this.onRemove,
    this.shrinkWrap = false,
    this.physics,
    this.padding = EdgeInsets.zero,
  });

  final List<FavoriteItem> items;
  final Future<void> Function(FavoriteItem item) onRemove;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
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
          shrinkWrap: shrinkWrap,
          physics:
              physics ??
              (shrinkWrap ? const NeverScrollableScrollPhysics() : null),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: (cardWidth - 20) / 1.1 + 40 + caption,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return FavoriteCard(
              item: item,
              onRemove: () => onRemove(item),
              onTap: () =>
                  GoRouter.of(context).push('/listings/${item.listing.id}'),
            );
          },
        );
      },
    );
  }
}
