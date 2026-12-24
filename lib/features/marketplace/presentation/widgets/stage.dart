import 'package:sone_see_yar/app/theme/app_colors.dart';
import 'package:sone_see_yar/shared/widgets/language_picker.dart';
import 'package:sone_see_yar/shared/widgets/glass_skeleton.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_buttons.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:sone_see_yar/l10n/strings.dart';
import 'package:sone_see_yar/shared/widgets/frost.dart';
import 'package:sone_see_yar/shared/widgets/glass/brand_emblem.dart';

import '../../application/controllers/storefront.dart';
import '../../domain/marketplace.dart';

import 'listing_card.dart';
import 'store_filters.dart';

import 'package:sone_see_yar/features/search/presentation/widgets/listing_search.dart';

class Stage extends ConsumerStatefulWidget {
  const Stage({super.key});
  @override
  ConsumerState<Stage> createState() => _StageState();
}

class _StageState extends ConsumerState<Stage> {
  final pages = CarouselSliderController();
  final active = ValueNotifier<int>(0);
  @override
  void dispose() {
    active.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final featured = ref.watch(featuredProvider);
    final slides = featured.value ?? const <Highlight>[];
    final play =
        slides.length > 1 &&
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.of(context)?.isCurrent == true &&
        !MediaQuery.disableAnimationsOf(context) &&
        MediaQuery.viewInsetsOf(context).bottom == 0;
    final width = MediaQuery.sizeOf(context).width;
    return Container(
      height: (width * 1.05).clamp(388.0, 468.0),
      decoration: BoxDecoration(
        color: AppPalette.of(context).isDark
            ? AppPalette.of(context).bg
            : const Color(0xffcbd3e1),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
        boxShadow: [
          BoxShadow(
            color: Color(0x20203975),
            blurRadius: 27,
            offset: Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (slides.isNotEmpty)
            CarouselSlider.builder(
              carouselController: pages,
              options: CarouselOptions(
                height: (width * 1.05).clamp(388.0, 468.0),
                viewportFraction: 1,
                autoPlay: play,
                enableInfiniteScroll: slides.length > 1,
                autoPlayInterval: const Duration(seconds: 6),
                autoPlayAnimationDuration: const Duration(milliseconds: 500),
                autoPlayCurve: Curves.easeInOutCubic,
                pauseAutoPlayOnTouch: true,
                onPageChanged: (index, _) => active.value = index,
              ),
              itemCount: slides.length,
              itemBuilder: (_, i, pageIndex) {
                final slide = slides[i];
                return slide.listing == null
                    ? Promo(slide)
                    : Feature(slide.listing!, origin: 'featured-$pageIndex');
              },
            ),
          const Positioned(
            left: 16,
            right: 16,
            top: 16,
            child: Column(
              children: [BrandHeader(), SizedBox(height: 11), ListingSearch()],
            ),
          ),
          if (slides.length > 1)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: ValueListenableBuilder<int>(
                valueListenable: active,
                builder: (_, index, _) {
                  final promo = slides[index % slides.length].listing == null;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (int i = 0; i < slides.length; i++)
                        Semantics(
                          button: true,
                          label: '${i + 1} / ${slides.length}',
                          selected: index == i,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: tap(() => pages.animateToPage(i)),
                            child: SizedBox(
                              width: 26,
                              height: 30,
                              child: Center(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 210),
                                  width: index == i ? 21 : 6,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: promo
                                        ? (index == i
                                              ? AppPalette.of(context).brand
                                              : AppPalette.of(context).muted
                                                    .withValues(alpha: .5))
                                        : index == i
                                        ? Colors.white
                                        : Colors.white54,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          if (slides.isEmpty && featured.isLoading)
            const Positioned.fill(
              top: 127,
              left: 12,
              right: 12,
              bottom: 56,
              child: Center(child: _BannerLoading()),
            )
          else if (slides.isEmpty)
            Positioned.fill(
              top: 130,
              child: Center(
                child: TextButton(
                  onPressed: tap(() => ref.invalidate(featuredProvider)),
                  child: Text(
                    context.tr('Refresh featured listings', 'ပြန်လည်ရယူရန်'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class Feature extends StatelessWidget {
  const Feature(this.item, {super.key, required this.origin});
  final String origin;
  final Listing item;
  @override
  Widget build(BuildContext context) => PressScale(
    onTap: () => openListing(context, item, origin: origin),
    child: Stack(
      fit: StackFit.expand,
      children: [
        FractionallySizedBox(
          heightFactor: .90,
          alignment: Alignment.bottomCenter,
          child: ClipRect(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.white],
                stops: [0, .17],
              ).createShader(r),
              child: Transform.scale(
                scale: 1.01,
                child: ListingPhotoHero(
                  id: item.id,
                  origin: origin,
                  child: ProductPhoto(item, large: true),
                ),
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, .25, .41, .61, 1],
              colors: AppPalette.of(context).isDark
                  ? const [
                      Color(0xff0e1626),
                      Color(0xe5192941),
                      Color(0x380e1626),
                      Color(0x100b1736),
                      Color(0x950b1736),
                    ]
                  : const [
                      Color(0xedeef4ff),
                      Color(0x8ce7f0ff),
                      Color(0x00e7f0ff),
                      Color(0x000b1736),
                      Color(0x620b1736),
                    ],
            ),
          ),
        ),
        Positioned(
          left: 17,
          top: 133,
          child: Frost(
            blur: 10,
            rim: 0x70ffffff,
            colors: const [Color(0x6913203b), Color(0x6913203b)],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.sparkles,
                    size: 13,
                    color: Color(0xfffff0b4),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    context.tr('Featured', 'အထူးကြော်ငြာ'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 30,
          left: 14,
          right: 14,
          child: Frost(
            blur: 19,
            radius: 25,
            rim: 0x70ffffff,
            colors: const [
              Color(0x91162037),
              Color(0x5e192543),
              Color(0x42ffffff),
            ],
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 14, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            height: 1.55,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          item.price,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21.5,
                            letterSpacing: -.6,
                            fontWeight: FontWeight.w900,
                            height: 1.38,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const CircleAvatar(
                    radius: 21,
                    backgroundColor: Color(0xe6ffffff),
                    child: Icon(LucideIcons.arrowUpRight, color: ink, size: 21),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class BrandHeader extends ConsumerWidget {
  const BrandHeader({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final small = MediaQuery.sizeOf(context).width <= 370;
    final size = small ? 34.0 : 39.0;
    final isBurmese = Localizations.localeOf(context).languageCode == 'my';
    final region = ref.watch(filtersProvider.select((m) => m['region']));
    return SizedBox(
      height: 46,
      child: Row(
        children: [
          CustomPaint(
            size: Size(small ? 30 : 39, 43),
            painter: BrandMark(dark: AppPalette.of(context).isDark),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    context.tr('Sone See Yar', 'ဆုံဆည်းရာ'),
                    style: TextStyle(
                      fontSize: small ? 17 : 21.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: isBurmese ? 0 : -.75,
                      color: AppPalette.of(context).ink,
                      height: 1.22,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                GestureDetector(
                  onTap: tap(() => showRegions(context)),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.mapPin,
                        size: 13,
                        color: AppPalette.of(context).isDark
                            ? AppPalette.of(context).muted
                            : const Color(0xff163766),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          region ?? (isBurmese ? 'မြန်မာ' : 'Myanmar'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppPalette.of(context).isDark
                                ? AppPalette.of(context).muted
                                : const Color(0xff163766),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        LucideIcons.chevronDown,
                        size: 13,
                        color: AppPalette.of(context).isDark
                            ? AppPalette.of(context).muted
                            : const Color(0xff163766),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: tap(() => chooseLanguage(context, ref)),
            child: Frost(
              child: SizedBox(
                height: size,
                width: 45,
                child: Center(
                  child: Text(
                    context.tr('EN', 'မြန်မာ', '中文'),
                    style: TextStyle(
                      color: AppPalette.of(context).ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          for (final entry in [
            (LucideIcons.heart, '/favorites'),
            (LucideIcons.userRound, '/profile'),
          ]) ...[
            SizedBox(width: small ? 4 : 8),
            GestureDetector(
              onTap: tap(() => context.go(entry.$2)),
              child: Frost(
                child: SizedBox.square(
                  dimension: size,
                  child: Icon(
                    entry.$1,
                    color: AppPalette.of(context).ink,
                    size: 21,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class Promo extends StatelessWidget {
  const Promo(this.slide, {super.key});
  final Highlight slide;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: slide.link == null
        ? null
        : tap(() async {
            await launchUrl(slide.link!, mode: LaunchMode.externalApplication);
          }),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: AppPalette.of(context).isDark
              ? const [Color(0xff0e1626), Color(0xff1b3049), Color(0xff1d2641)]
              : const [Color(0xffeef4ff), Color(0xffdce8ff), Color(0xffe5e9ff)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 127, 12, 28),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: CachedNetworkImage(
                  imageUrl: slide.banner!,
                  fit: BoxFit.contain,
                  memCacheWidth: 1440,
                  fadeOutDuration: Duration.zero,
                  placeholder: (_, _) => const _BannerLoading(),
                  errorWidget: (_, _, _) => const _BannerFrame(
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Center(child: Icon(LucideIcons.image)),
                    ),
                  ),
                  // Clip the actual image, even while the loader has different bounds.
                  imageBuilder: (_, provider) => Center(
                    child: _BannerFrame(
                      child: Image(image: provider, fit: BoxFit.contain),
                    ),
                  ),
                ),
              ),
            ),
            if (slide.title.isNotEmpty || slide.link != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 5, 6, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        slide.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppPalette.of(context).ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (slide.link != null)
                      Icon(
                        LucideIcons.arrowUpRight,
                        color: AppPalette.of(context).ink,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _BannerLoading extends StatelessWidget {
  const _BannerLoading();
  @override
  Widget build(BuildContext context) => const _BannerFrame(
    child: AspectRatio(
      aspectRatio: 16 / 9,
      child: GlassShimmer(child: ColoredBox(color: Colors.white)),
    ),
  );
}

class _BannerFrame extends StatelessWidget {
  const _BannerFrame({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      borderRadius: BorderRadius.all(Radius.circular(18)),
      boxShadow: [
        BoxShadow(
          color: Color(0x20244584),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}
