import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:sone_see_yar/l10n/strings.dart';
import 'package:sone_see_yar/shared/widgets/frost.dart';

import '../../application/controllers/storefront.dart';
import '../../domain/marketplace.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:sone_see_yar/features/chat/presentation/widgets/start_chat.dart';
import 'package:sone_see_yar/core/services/session.dart';

class ProductPhoto extends StatelessWidget {
  const ProductPhoto(this.item, {super.key, this.large = false});
  final Listing item;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final image = item.image;
    const missing = ColoredBox(
      color: Color(0xffd7e1ee),
      child: Center(child: Icon(LucideIcons.image, color: muted)),
    );
    if (image == null) return missing;
    return CachedNetworkImage(
      imageUrl: image,
      fit: BoxFit.cover,
      memCacheWidth: large ? 1000 : 480,
      errorWidget: (_, _, _) => missing,
    );
  }
}

class ListingCard extends ConsumerWidget {
  const ListingCard(this.item, {super.key});
  final Listing item;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liked = ref.watch(likesProvider.select((s) => s.contains(item.id)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                onTap: tap(() => openListing(context, item)),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(23),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x151d3552),
                        blurRadius: 15,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(23),
                    child: ProductPhoto(item),
                  ),
                ),
              ),
              Positioned(
                right: 9,
                top: 9,
                child: GestureDetector(
                  onTap: tap(() async {
                    if (ref.read(sessionTokenProvider) == null) {
                      context.go(
                        Uri(
                          path: '/login',
                          queryParameters: const {'next': '/favorites'},
                        ).toString(),
                      );
                      return;
                    }
                    try {
                      await ref.read(likesProvider.notifier).toggle(item);
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.tr(
                                'Could not update favorites',
                                'မသိမ်းနိုင်ပါ',
                              ),
                            ),
                          ),
                        );
                      }
                    }
                  }),
                  child: Frost(
                    blur: 6,
                    colors: const [Color(0xdcffffff), Color(0x99ffffff)],
                    child: SizedBox.square(
                      dimension: 33,
                      child: Icon(
                        liked ? Icons.favorite : LucideIcons.heart,
                        size: 18,
                        color: liked ? const Color(0xffed586c) : ink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: tap(() => openListing(context, item)),
          child: SizedBox(
            height: 78,
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.price,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.35,
                      color: ink,
                    ),
                  ),
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.7,
                      color: ink,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(LucideIcons.mapPin, size: 12, color: muted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          item.location ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: muted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

void openListing(BuildContext context, Listing item) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ListingSheet(item),
  );
}

class ListingSheet extends StatelessWidget {
  const ListingSheet(this.item, {super.key});
  final Listing item;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: ProductPhoto(item, large: true),
            ),
          ),
          const SizedBox(height: 16),
          Text(item.title, style: Theme.of(context).textTheme.titleLarge),
          Row(
            children: [
              Expanded(
                child: Text(
                  item.price,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    color: ink,
                  ),
                ),
              ),
              StartChat(item.id),
            ],
          ),
          Text(item.location ?? ''),
        ],
      ),
    ),
  );
}
