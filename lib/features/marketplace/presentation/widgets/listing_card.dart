import '../../../my_listings/presentation/widgets/mark_sold_sheet.dart';
import '../../application/providers.dart';

import 'package:sone_see_yar/app/theme/app_colors.dart';
import 'package:sone_see_yar/shared/widgets/glass_skeleton.dart';
import 'package:sone_see_yar/shared/widgets/glass_background.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_buttons.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_states.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:sone_see_yar/shared/widgets/action_bar.dart';
import 'package:sone_see_yar/shared/models/payload.dart';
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
import 'package:sone_see_yar/features/auth/application/controllers/current_user_controller.dart';

class ProductPhoto extends StatelessWidget {
  const ProductPhoto(this.item, {super.key, this.large = false});
  final Listing item;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final image = item.image;
    final missing = ColoredBox(
      color: AppPalette.of(context).isDark
          ? AppPalette.of(context).soft
          : const Color(0xffd7e1ee),
      child: Center(
        child: Icon(LucideIcons.image, color: AppPalette.of(context).muted),
      ),
    );
    if (image == null) return missing;
    return CachedNetworkImage(
      imageUrl: image,
      placeholder: (_, _) => const GlassSkeleton(height: 468),
      fit: BoxFit.cover,
      memCacheWidth: large ? 1000 : 480,
      errorWidget: (_, _, _) => missing,
    );
  }
}

typedef ListingTransition = ({Listing item, String origin});

class ListingPhotoHero extends StatelessWidget {
  const ListingPhotoHero({
    super.key,
    required this.id,
    required this.origin,
    required this.child,
  });
  final String id;
  final String? origin;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (origin == null || MediaQuery.disableAnimationsOf(context)) return child;
    return Hero(
      tag: (id: id, origin: origin!),
      transitionOnUserGestures: true,
      // Keep the tapped thumbnail in flight while the full gallery loads.
      flightShuttleBuilder: (_, animation, direction, from, to) {
        final thumbnail = direction == HeroFlightDirection.push ? from : to;
        return ClipRRect(
          key: ValueKey('listing-flight-$origin'),
          borderRadius: BorderRadius.circular(23),
          child: (thumbnail.widget as Hero).child,
        );
      },
      child: child,
    );
  }
}

double listingCaptionHeight(BuildContext context) {
  final scale = MediaQuery.textScalerOf(context);
  return (12 +
          scale.scale(16) * 1.5 +
          scale.scale(13) * 1.7 +
          scale.scale(11) * 1.6)
      .clamp(78.0, double.infinity);
}

class ListingCard extends ConsumerWidget {
  const ListingCard(this.item, {super.key, required this.origin});
  final String origin;
  final Listing item;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              PressScale(
                onTap: () => openListing(context, item, origin: origin),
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
                    child: ListingPhotoHero(
                      id: item.id,
                      origin: origin,
                      child: ProductPhoto(item),
                    ),
                  ),
                ),
              ),
              Positioned(right: 9, top: 9, child: _Heart(item)),
            ],
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: tap(() => openListing(context, item, origin: origin)),
          child: SizedBox(
            height: listingCaptionHeight(context),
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
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.35,
                      color: AppPalette.of(context).ink,
                    ),
                  ),
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.7,
                      color: AppPalette.of(context).ink,
                    ),
                  ),
                  Row(
                    children: [
                      Icon(
                        LucideIcons.mapPin,
                        size: 12,
                        color: AppPalette.of(context).muted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          item.location ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppPalette.of(context).muted,
                          ),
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

void openListing(BuildContext context, Listing item, {required String origin}) {
  context.push(
    '/listing/${Uri.encodeComponent(item.id)}',
    extra: (item: item, origin: origin),
  );
}

class _Heart extends ConsumerWidget {
  const _Heart(this.item, {this.size = 33});
  final Listing item;
  final double size;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liked = ref.watch(likesProvider.select((s) => s.contains(item.id)));
    return PressScale(
      onTap: () async {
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
                  context.tr('Could not update favorites', 'မသိမ်းနိုင်ပါ'),
                ),
              ),
            );
          }
        }
      },
      child: Frost(
        blur: 6,
        colors: AppPalette.of(context).isDark
            ? const [Color(0xed24344c), Color(0xdb102139)]
            : const [Color(0xdcffffff), Color(0x99ffffff)],
        child: SizedBox.square(
          dimension: size,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 380),
            transitionBuilder: (child, motion) {
              final scale = TweenSequence<double>([
                TweenSequenceItem(
                  tween: Tween(begin: .8, end: 1.36),
                  weight: 40,
                ),
                TweenSequenceItem(
                  tween: Tween(begin: 1.36, end: 1),
                  weight: 60,
                ),
              ]).animate(motion);
              return FadeTransition(
                opacity: motion,
                child: ScaleTransition(scale: scale, child: child),
              );
            },
            child: Icon(
              key: ValueKey(liked),
              liked ? Icons.favorite : LucideIcons.heart,
              size: 18,
              color: liked
                  ? const Color(0xffed586c)
                  : AppPalette.of(context).ink,
            ),
          ),
        ),
      ),
    );
  }
}

class ListingDetailPage extends ConsumerWidget {
  const ListingDetailPage(this.item, {super.key, this.origin});
  final String? origin;
  final Listing item;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(detailsProvider(item.id));
    final data = detail.value?.value;
    final failure = detail.error;
    final unavailable =
        failure is AppFailure &&
        (failure.kind == FailureKind.notFound ||
            failure.status == 404 ||
            failure.status == 410);
    final similar =
        ref.watch(similarProvider(item.id)).value ?? const <Listing>[];
    final photos = [
      for (final image in (data?['images'] as List? ?? []).whereType<Fields>())
        if ((image['large'] ?? image['medium']) case final String url) url,
    ];
    final posted = DateTime.tryParse(data?['posted_at']?.toString() ?? '')
        ?.toLocal();
    final seller = data?['seller'];
    final sellerId = seller?['id']?.toString();
    final session = ref.watch(sessionStatusProvider);
    final viewerId = ref.watch(currentUserProvider.select((u) => u.value?.id));
    final canContactSeller =
        data != null &&
        (session == SessionStatus.guest ||
            (session == SessionStatus.authenticated &&
                viewerId != null &&
                viewerId.isNotEmpty &&
                sellerId != null &&
                sellerId.isNotEmpty &&
                sellerId != viewerId));
    final since = DateTime.tryParse(seller?['member_since']?.toString() ?? '')
        ?.year;
    final location = data?['location'];
    final place =
        location?['township']?['name'] ?? location?['label'] ?? item.location;
    final categoryName = data?['category']?['name'];
    final headerTitle = categoryName is String && categoryName.isNotEmpty
        ? context.trTerm(categoryName)
        : context.tr('Details', 'အသေးစိတ်');
    final specs = [
      location?['region']?['name'],
      if (data?['condition_label'] case final String condition)
        context.trTerm(condition),
    ].whereType<String>().join(' · ');
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: const ActionBar(index: -1),
      body: GlassBackground(
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 128),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GlassIconButton(
                      icon: LucideIcons.arrowLeft,
                      semanticLabel: MaterialLocalizations.of(context)
                          .backButtonTooltip,
                      onTap: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/');
                        }
                      },
                    ),
                    Expanded(
                      child: Text(
                        headerTitle,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 42),
                  ],
                ),
                const SizedBox(height: 16),
                if (data == null && detail.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: unavailable
                        ? GlassEmptyState(
                            icon: LucideIcons.packageX,
                            title: context.tr(
                              'Listing not found',
                              'ကြော်ငြာ မတွေ့ပါ',
                            ),
                            body: context.tr(
                              'This listing is no longer available.',
                              'ဤကြော်ငြာကို မရနိုင်တော့ပါ။',
                            ),
                          )
                        : GlassErrorState(
                            error: failure,
                            message: context.tr(
                              'Could not load this listing. Check your connection and try again.',
                              'ဤကြော်ငြာကို မရယူနိုင်ပါ။ အင်တာနက်စစ်ပြီး ထပ်စမ်းပါ။',
                            ),
                            onRetry: () =>
                                ref.invalidate(detailsProvider(item.id)),
                          ),
                  )
                else ...[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 340),
                    child: AspectRatio(
                      aspectRatio: 1.28,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(23),
                        child: ListingPhotoHero(
                          id: item.id,
                          origin: origin,
                          child: photos.isEmpty
                              ? ProductPhoto(item, large: true)
                              : CarouselSlider.builder(
                                  itemCount: photos.length,
                                  options: CarouselOptions(
                                    viewportFraction: 1,
                                    aspectRatio: 1.28,
                                    enableInfiniteScroll: false,
                                  ),
                                  itemBuilder: (_, i, _) => Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      CachedNetworkImage(
                                        imageUrl: photos[i],
                                        placeholder: (_, _) =>
                                            i == 0 && item.image != null
                                            ? ProductPhoto(
                                                item,
                                                large:
                                                    origin?.startsWith(
                                                      'featured-',
                                                    ) ==
                                                    true,
                                              )
                                            : const GlassSkeleton(height: 340),
                                        fit: BoxFit.cover,
                                        memCacheWidth: 1150,
                                        errorWidget: (_, _, _) =>
                                            const Icon(LucideIcons.image),
                                      ),
                                      if (photos.length > 1)
                                        Positioned(
                                          bottom: 12,
                                          right: 12,
                                          child: Chip(
                                            label: Text(
                                              '${i + 1} / ${photos.length}',
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          data?['price_display'] ?? item.price,
                          style: TextStyle(
                            color: AppPalette.of(context).brand,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _Heart(item, size: 42),
                    ],
                  ),
                  Text(
                    data?['title'] ?? item.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  if (place != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.mapPin,
                            size: 15,
                            color: AppPalette.of(context).muted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              place,
                              style: TextStyle(
                                color: AppPalette.of(context).muted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (detail.isLoading && data == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: GlassSkeleton(rows: 2),
                    ),
                  if (specs.isNotEmpty || data?['views_count'] != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 5,
                        children: [
                          if (specs.isNotEmpty) Text(specs),
                          if (data?['views_count'] != null) ...[
                            const Icon(LucideIcons.eye, size: 18),
                            Text(data!['views_count'].toString()),
                          ],
                        ],
                      ),
                    ),
                  if (seller != null)
                    PressScale(
                      onTap: seller['id'] == null
                          ? null
                          : () => context.push("/sellers/${seller['id']}"),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Row(
                          children: [
                            const Icon(LucideIcons.circleUserRound, size: 21),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                [
                                  seller['name'],
                                  seller['shop']?['name'],
                                  since,
                                ].whereType<Object>().join(' · '),
                              ),
                            ),
                            const Icon(LucideIcons.chevronRight, size: 20),
                          ],
                        ),
                      ),
                    ),
                  if (posted != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        '${MaterialLocalizations.of(context).formatMediumDate(posted)} · ${TimeOfDay.fromDateTime(posted).format(context)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  const Divider(height: 1),
                  if (data?['is_sold'] == true ||
                      data?['status'] == 'sold') ...[
                    const SizedBox(height: 12),
                    Chip(label: Text(context.tr('Sold', 'ရောင်းပြီး'))),
                  ] else if (session == SessionStatus.authenticated &&
                      viewerId != null &&
                      viewerId.isNotEmpty &&
                      viewerId == sellerId &&
                      (data?['status'] ?? 'active') == 'active') ...[
                    const SizedBox(height: 12),
                    if (data?['can']?['mark_sold'] != false)
                      GlassPrimaryButton(
                        auth: false,
                        label: context.tr(
                          'Sold Out',
                          'ရောင်းပြီးအဖြစ် မှတ်ရန်',
                          '标记为已售',
                        ),
                        icon: LucideIcons.badgeCheck,
                        onPressed: () => showProductSoldSheet(context, (
                          id: item.id,
                          title: data?['title']?.toString() ?? item.title,
                        )),
                      ),
                    if (data?['can']?['edit'] != false) ...[
                      const SizedBox(height: 8),
                      GlassSecondaryButton(
                        label: context.tr(
                          'Edit listing',
                          'ကြော်ငြာပြင်ရန်',
                          '编辑商品',
                        ),
                        icon: LucideIcons.pencil,
                        onPressed: () async {
                          await context.push(
                            '/profile/listings/${item.id}/edit',
                          );
                          if (!context.mounted) return;
                          ref.invalidate(detailsProvider(item.id));
                          ref.invalidate(featuredProvider);
                          ref.invalidate(listingsProvider);
                        },
                      ),
                    ],
                  ] else if (canContactSeller) ...[
                    const SizedBox(height: 12),
                    StartChat(item.id),
                    if (data['can_call'] == true)
                      TextButton.icon(
                        label: Text(
                          context.tr(
                            'Call seller',
                            'ရောင်းသူကို ဖုန်းခေါ်ရန်',
                            '致电卖家',
                          ),
                        ),
                        onPressed: tap(() {
                          if (ref.read(sessionTokenProvider) == null) {
                            context.go('/login');
                            return;
                          }
                          showDialog<void>(
                            context: context,
                            builder: (_) => PhoneDialog(item.id),
                          );
                        }),
                        icon: const Icon(LucideIcons.phone),
                      ),
                  ],
                  if (detail.hasError ||
                      (detail.value?.saved == true &&
                          detail.value?.refreshing == false))
                    RetryPanel(
                      () => ref.invalidate(detailsProvider(item.id)),
                      saved: detail.value?.saved == true,
                    ),
                  if (data != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      context.tr('Details', 'အသေးစိတ်'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      data['description'] ?? '',
                      style: const TextStyle(height: 1.55),
                    ),
                    Wrap(
                      spacing: 6,
                      children: [
                        if (data['condition_label'] != null)
                          Chip(
                            label: Text(
                              context.trTerm(
                                data['condition_label'].toString(),
                              ),
                            ),
                          ),
                        for (final a in data['attributes'] ?? [])
                          Chip(
                            label: Text(
                              '${context.trTerm(a['name']?.toString() ?? '')} · '
                              '${context.trTerm((a['display_value'] ?? a['value'] ?? '').toString())}',
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ],
                  if (similar.isNotEmpty) ...[
                    Text(
                      context.tr('Similar listings', 'ဆင်တူကြော်ငြာများ'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 152 + listingCaptionHeight(context),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: similar.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => SizedBox(
                          width: 155,
                          child: ListingCard(
                            similar[i],
                            origin: 'similar-${item.id}-$i',
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PhoneDialog extends ConsumerWidget {
  const PhoneDialog(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => AlertDialog(
    title: Text(context.tr('Contact seller', 'ရောင်းသူ')),
    content: ref
        .watch(contactProvider(id))
        .when(
          loading: () => const GlassSkeleton(),
          error: (error, _) => RetryPanel(
            () => ref.invalidate(contactProvider(id)),
            error: error,
          ),
          data: (data) {
            final number =
                data['phone']?.toString().replaceAll(RegExp(r'[ ()-]'), '') ??
                '';
            final tel = RegExp(r'^\+?[0-9]{5,15}$').hasMatch(number)
                ? Uri(scheme: 'tel', path: number)
                : null;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SelectableText(data['phone'] ?? ''),
                if (tel?.scheme == 'tel')
                  FilledButton.icon(
                    onPressed: tap(() async {
                      try {
                        if (await launchUrl(tel!)) return;
                      } catch (_) {}
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.tr(
                                'Cannot open dialer',
                                'ဖုန်းခေါ်၍ မရပါ',
                                '无法打开拨号器',
                              ),
                            ),
                          ),
                        );
                      }
                    }),
                    icon: const Icon(LucideIcons.phone),
                    label: Text(context.tr('Call', 'ဖုန်းခေါ်ရန်')),
                  ),
              ],
            );
          },
        ),
  );
}
