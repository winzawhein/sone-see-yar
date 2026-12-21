import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/services/session.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/action_bar.dart';
import '../../../../shared/widgets/glass/glass_backdrop.dart';
import '../../../../shared/widgets/glass/glass_chip.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_list_row.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../../shared/widgets/glass/glass_toast.dart';
import '../../../../shared/widgets/more_button.dart';
import '../../../marketplace/presentation/widgets/listing_card.dart';
import '../../application/controllers/public_shop_controller.dart';
import '../../domain/entities/shop.dart';

class PublicShopPage extends ConsumerWidget {
  const PublicShopPage({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final shopAsync = ref.watch(publicShopProvider(slug));
    return Scaffold(
      extendBody: true,
      backgroundColor: palette.bg,
      bottomNavigationBar: const ActionBar(index: -1),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const GlassBackdropBlobs(),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                GlassPageHeader(
                  title: context.tr('Shop', 'ဆိုင်'),
                  onBack: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/');
                    }
                  },
                ),
                Expanded(
                  child: shopAsync.when(
                    loading: () => ListView(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
                      children: const [GlassLoading(cards: 3, cardHeight: 150)],
                    ),
                    error: (error, _) => _ShopError(
                      error: error,
                      onRetry: () => ref.invalidate(publicShopProvider(slug)),
                    ),
                    data: (shop) => _ShopBody(slug: slug, shop: shop),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _ignoreFailure(Future<Object?> future) async {
  try {
    await future;
  } catch (_) {
    /* Pull-to-refresh keeps the last visible data on failure. */
  }
}

Future<void> _copyValue(BuildContext context, String value) async {
  await Clipboard.setData(ClipboardData(text: value));
  if (context.mounted) {
    showGlassToast(context, context.tr('Copied', 'ကူးယူပြီး'));
  }
}

Future<void> _openExternal(BuildContext context, String url) async {
  final uri = Uri.tryParse(url.trim());
  if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty) {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      /* Fall back to copying the link. */
    }
  }
  if (context.mounted) {
    await _copyValue(context, url);
  }
}

class _ShopError extends StatelessWidget {
  const _ShopError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = error is AppFailure ? error as AppFailure : null;
    final unavailable =
        failure != null &&
        (failure.kind == FailureKind.notFound ||
            failure.status == 404 ||
            failure.status == 410);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 130),
      children: [
        if (unavailable)
          GlassEmptyState(
            icon: LucideIcons.store,
            title: context.tr('Shop not found', 'ဆိုင် မတွေ့ပါ'),
            body: context.tr(
              'This shop is not available or is no longer public.',
              'ဤဆိုင်ကို မရနိုင်ပါ သို့မဟုတ် အများမမြင်နိုင်တော့ပါ။',
            ),
          )
        else
          GlassErrorState(
            message: context.tr(
              'Could not load this shop. Check your connection and try again.',
              'ဤဆိုင်ကို မရယူနိုင်ပါ။ အင်တာနက်စစ်ပြီး ထပ်စမ်းပါ။',
            ),
            onRetry: onRetry,
          ),
      ],
    );
  }
}

class _ShopBody extends ConsumerWidget {
  const _ShopBody({required this.slug, required this.shop});

  final String slug;
  final Shop shop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final listingsAsync = ref.watch(publicShopListingsProvider(slug));
    final page = listingsAsync.value;
    final count = page?.meta?.total ?? shop.activeListingsCount;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(publicShopProvider(slug));
        await Future.wait([
          _ignoreFailure(ref.read(publicShopProvider(slug).future)),
          ref.read(publicShopListingsProvider(slug).notifier).refresh(),
        ]);
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.pixels >=
              notification.metrics.maxScrollExtent - 320) {
            ref.read(publicShopListingsProvider(slug).notifier).loadMore();
          }
          return false;
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              sliver: SliverToBoxAdapter(child: _ShopHeader(shop: shop)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              sliver: SliverToBoxAdapter(
                child: _ShopInfo(slug: slug, shop: shop),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Icon(LucideIcons.layers, size: 19, color: palette.brand),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.tr('Listings', 'ကြော်ငြာများ'),
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    if (count != null)
                      Text(
                        context.tr('$count listings', 'ကြော်ငြာ $count ခု', '$count 件商品'),
                        style: TextStyle(
                          color: palette.muted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: listingsAsync.when(
                loading: () => const SliverToBoxAdapter(
                  child: GlassLoading(cards: 2, cardHeight: 180),
                ),
                error: (error, _) => SliverToBoxAdapter(
                  child: GlassErrorState(
                    message: context.tr(
                      'Could not load this shop’s listings.',
                      'ဤဆိုင်၏ ကြော်ငြာများကို မရယူနိုင်ပါ။',
                    ),
                    onRetry: () =>
                        ref.invalidate(publicShopListingsProvider(slug)),
                  ),
                ),
                data: (page) {
                  if (page.items.isEmpty) {
                    return SliverToBoxAdapter(
                      child: GlassEmptyState(
                        icon: LucideIcons.store,
                        title: context.tr(
                          'No listings yet',
                          'ကြော်ငြာ မရှိသေးပါ',
                        ),
                        body: context.tr(
                          'This shop has no active listings right now.',
                          'ဤဆိုင်တွင် လက်ရှိ ကြော်ငြာ မရှိသေးပါ။',
                        ),
                      ),
                    );
                  }
                  final width = MediaQuery.sizeOf(context).width;
                  final layout = SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisExtent: ((width - 44) / 2) / 1.03 + 78,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 18,
                  );
                  final items = page.items;
                  return SliverMainAxisGroup(
                    slivers: [
                      SliverGrid.builder(
                        gridDelegate: layout,
                        itemCount: items.length,
                        itemBuilder: (_, index) => ListingCard(
                          items[index],
                          origin: 'shop-$slug-$index',
                        ),
                      ),
                      if (page.hasMore ||
                          page.loadingMore ||
                          page.loadMoreError != null)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 10, bottom: 12),
                            child: MoreButton(
                              busy: page.loadingMore,
                              failed: page.loadMoreError != null,
                              next: () => ref
                                  .read(
                                    publicShopListingsProvider(slug).notifier,
                                  )
                                  .loadMore(),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 128)),
          ],
        ),
      ),
    );
  }
}

class _ShopHeader extends StatelessWidget {
  const _ShopHeader({required this.shop});

  final Shop shop;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final coverUrl = shop.cover?.large ?? shop.cover?.medium;
    final logoUrl = shop.logo?.medium ?? shop.logo?.thumb;
    final description = shop.description?.trim();
    final sellerName = shop.sellerName?.trim();
    final sameAsShop = sellerName == shop.name;
    final memberYear = shop.sellerMemberSince == null
        ? null
        : formatYangon(shop.sellerMemberSince, pattern: 'yyyy');
    final hasSeller =
        sellerName != null &&
        sellerName.isNotEmpty &&
        (!sameAsShop || shop.sellerId != null || memberYear != null);

    return GlassPanel(
      radius: 24,
      blur: 22,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 124,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: coverUrl == null
                        ? const _CoverFallback()
                        : CachedNetworkImage(
                            imageUrl: coverUrl,
                            fit: BoxFit.cover,
                            errorListener: (_) {},
                            errorWidget: (_, _, _) => const _CoverFallback(),
                          ),
                  ),
                ),
                Positioned(
                  left: 12,
                  bottom: -24,
                  child: _ShopLogo(imageUrl: logoUrl, name: shop.name),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  shop.name,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ),
              if (shop.isVerified) ...[
                const SizedBox(width: 8),
                GlassChip(
                  label: context.tr('Verified', 'အတည်ပြုပြီး'),
                  variant: GlassChipVariant.success,
                  icon: LucideIcons.badgeCheck,
                ),
              ],
            ],
          ),
          if (description != null && description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(
                color: palette.muted,
                fontSize: 13.5,
                height: 1.55,
              ),
            ),
          ],
          if (hasSeller) ...[
            const SizedBox(height: 10),
            GlassListRow(
              title: sameAsShop
                  ? context.tr('Seller profile', 'ရောင်းသူ ပရိုဖိုင်')
                  : sellerName,
              subtitle: [
                if (sameAsShop) sellerName,
                if (memberYear != null)
                  context
                      .tr('Seller since :year', 'ရောင်းသူ :year မှစ၍')
                      .replaceAll(':year', memberYear),
              ].join(' · '),
              leading: const GlassIconTile(icon: LucideIcons.circleUserRound),
              onTap: shop.sellerId == null
                  ? null
                  : () => context.push(
                      '/sellers/${Uri.encodeComponent(shop.sellerId!)}',
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CoverFallback extends StatelessWidget {
  const _CoverFallback();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.isDark
              ? const [Color(0xff213a66), Color(0xff3a2b63)]
              : const [Color(0xffa9d9ff), Color(0xffc9b9ff)],
        ),
      ),
    );
  }
}

class _ShopLogo extends StatelessWidget {
  const _ShopLogo({required this.imageUrl, required this.name});

  final String? imageUrl;
  final String name;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final fallback = Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: palette.ctaGradient),
      ),
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 25,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    return Container(
      width: 68,
      height: 68,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: palette.isDark ? const Color(0xff1a2438) : Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Color(0x33233d75),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: imageUrl == null
            ? fallback
            : CachedNetworkImage(
                imageUrl: imageUrl!,
                fit: BoxFit.cover,
                errorListener: (_) {},
                errorWidget: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

class _ShopInfo extends ConsumerWidget {
  const _ShopInfo({required this.slug, required this.shop});

  final String slug;
  final Shop shop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final token = ref.watch(sessionTokenProvider);
    final place =
        shop.location?.label ??
        shop.location?.townshipName ??
        shop.location?.name;
    final address = shop.address?.trim();
    final hours = shop.openingHours?.trim();
    final facebook = shop.facebookUrl?.trim();
    final rows =
        <
          ({
            IconData icon,
            String title,
            String? subtitle,
            Widget? trailing,
            VoidCallback? onTap,
          })
        >[
          if (place != null && place.trim().isNotEmpty)
            (
              icon: LucideIcons.mapPin,
              title: context.tr('Location', 'တည်နေရာ'),
              subtitle: place.trim(),
              trailing: null,
              onTap: null,
            ),
          if (address != null && address.isNotEmpty && address != place?.trim())
            (
              icon: LucideIcons.navigation,
              title: context.tr('Address', 'လိပ်စာ'),
              subtitle: address,
              trailing: null,
              onTap: null,
            ),
          if (hours != null && hours.isNotEmpty)
            (
              icon: LucideIcons.clock,
              title: context.tr('Opening hours', 'ဖွင့်ချိန်'),
              subtitle: hours,
              trailing: null,
              onTap: null,
            ),
          if (shop.phonesHidden)
            (
              icon: LucideIcons.phone,
              title: context.tr('Phone numbers', 'ဖုန်းနံပါတ်များ'),
              subtitle: context.tr(
                'Log in to see phone numbers.',
                'ဖုန်းနံပါတ်ကြည့်ရန် အကောင့်ဝင်ပါ။',
              ),
              trailing: Icon(
                LucideIcons.lockKeyhole,
                size: 18,
                color: AppPalette.of(context).muted,
              ),
              onTap: token == null
                  ? () {
                      final location = Uri(
                        path: '/login',
                        queryParameters: {'next': '/shops/$slug'},
                      ).toString();
                      context.push(location);
                    }
                  : null,
            )
          else
            for (final phone in shop.phones.where((p) => p.trim().isNotEmpty))
              (
                icon: LucideIcons.phone,
                title: phone.trim(),
                subtitle: context.tr('Phone', 'ဖုန်း'),
                trailing: Icon(
                  LucideIcons.copy,
                  size: 16,
                  color: AppPalette.of(context).muted,
                ),
                onTap: () => _copyValue(context, phone.trim()),
              ),
          if (facebook != null && facebook.isNotEmpty)
            (
              icon: LucideIcons.globe,
              title: context.tr('Facebook page', 'ဖေ့စ်ဘုတ်စာမျက်နှာ'),
              subtitle: facebook,
              trailing: Icon(
                LucideIcons.externalLink,
                size: 17,
                color: AppPalette.of(context).muted,
              ),
              onTap: () => _openExternal(context, facebook),
            ),
        ];
    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }
    return GlassPanel(
      radius: 22,
      blur: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            GlassListRow(
              title: rows[i].title,
              subtitle: rows[i].subtitle,
              leading: GlassIconTile(icon: rows[i].icon),
              trailing: rows[i].trailing,
              showDivider: i < rows.length - 1,
              onTap: rows[i].onTap,
            ),
        ],
      ),
    );
  }
}
