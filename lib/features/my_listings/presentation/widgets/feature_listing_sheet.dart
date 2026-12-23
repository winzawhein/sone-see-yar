import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_chip.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_sheet.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../featured/application/controllers/featured_controller.dart';
import '../../../featured/domain/entities/featured.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../domain/entities/my_listing.dart';

Future<bool?> showFeatureListingSheet(
  BuildContext context, {
  required MyListing listing,
}) {
  return showGlassBottomSheet<bool>(
    context: context,
    title: context.tr('Feature listing', 'ထိပ်တင်ကြော်ငြာ'),
    builder: (_) => _FeatureListingSheet(
      listing: listing,
      parentContext: context,
    ),
  );
}

class _FeatureListingSheet extends ConsumerWidget {
  const _FeatureListingSheet({
    required this.listing,
    required this.parentContext,
  });
  final MyListing listing;
  final BuildContext parentContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final provider = featureListingControllerProvider(listing.id);
    final async = ref.watch(provider);
    final billing = ref.watch(billingEnabledProvider);
    return async.when(
      loading: () => const SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.only(top: 8),
          child: GlassLoading(cards: 2, cardHeight: 110),
        ),
      ),
      error: (error, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: GlassErrorState(
          error: error,
          message: context.tr(
            'Could not load the feature offer. Check your connection.',
            'ထိပ်တင်ရန် ကမ်းလှမ်းချက်ကို မရယူနိုင်ပါ။ အင်တာနက်စစ်ပါ။',
          ),
          onRetry: () => ref.invalidate(provider),
        ),
      ),
      data: (state) {
        final offer = state.offer;
        final controller = ref.read(provider.notifier);
        final success =
            state.message != null &&
            state.failure == null &&
            !state.submitting;
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ListingMiniCard(listing: state.listing ?? listing),
              if (state.message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: GlassBanner(
                    tone: success
                        ? GlassBannerTone.success
                        : GlassBannerTone.error,
                    message: state.message!,
                  ),
                ),
              if (offer == null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: GlassBanner(
                    tone: GlassBannerTone.warning,
                    message: context.tr(
                      'The feature offer is unavailable right now.',
                      'ထိပ်တင်ရန် ကမ်းလှမ်းချက် မရနိုင်သေးပါ။',
                    ),
                  ),
                )
              else ...[
                const SizedBox(height: 12),
                GlassPanel(
                  radius: 20,
                  blur: 18,
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            LucideIcons.sparkles,
                            size: 19,
                            color: palette.brand,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              context.tr(
                                'Feature with points',
                                'ပွိုင့်ဖြင့် ထိပ်တင်ရန်',
                              ),
                              style: TextStyle(
                                color: palette.ink,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          GlassChip(
                            label: context.tr(
                              '${offer.pointsBalance} points',
                              'ပွိုင့် ${offer.pointsBalance}', '${offer.pointsBalance} 积分',
                            ),
                            variant: GlassChipVariant.brand,
                            icon: LucideIcons.star,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        offer.freeAvailable
                            ? context
                                  .tr(
                                    'Feature this listing free for :days days.',
                                    'ဤကြော်ငြာကို ရက် :days ပတ်လုံး အခမဲ့ ထိပ်တင်ပါ။',
                                  )
                                  .replaceAll(
                                    ':days',
                                    '${offer.durationDays}',
                                  )
                            : context
                                  .tr(
                                    'Feature for :days days for :points points.',
                                    'ရက် :days အတွက် ပွိုင့် :points ဖြင့် ထိပ်တင်ပါ။',
                                  )
                                  .replaceAll(
                                    ':days',
                                    '${offer.durationDays}',
                                  )
                                  .replaceAll(
                                    ':points',
                                    '${offer.pointsCost}',
                                  ),
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 13.5,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (offer.currentFeatureId != null) ...[
                        const SizedBox(height: 8),
                        GlassBanner(
                          tone: GlassBannerTone.warning,
                          message: context.tr(
                            'This replaces your current promotion immediately. Unused time and points will not be refunded.',
                            'လက်ရှိ ထိပ်တင်ထားမှုကို ချက်ချင်း အစားထိုးမည်ဖြစ်ပြီး ကျန်ရှိသော အချိန်နှင့် ပွိုင့်များ ပြန်အမ်းမည်မဟုတ်ပါ။',
                          ),
                        ),
                      ],
                      if (!offer.hasEnoughPoints) ...[
                        const SizedBox(height: 8),
                        Text(
                          context.tr(
                            'You do not have enough points.',
                            'ပွိုင့် မလုံလောက်ပါ။',
                          ),
                          style: TextStyle(
                            color: palette.isDark
                                ? const Color(0xffffbaba)
                                : palette.authError,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 13),
                      if (success)
                        GlassPrimaryButton(
                          label: context.tr('Done', 'ပြီးပါပြီ'),
                          auth: false,
                          onPressed: () =>
                              Navigator.of(context).maybePop(true),
                        )
                      else
                        GlassPrimaryButton(
                          label: context.tr(
                            'Feature listing',
                            'ကြော်ငြာ ထိပ်တင်ရန်',
                          ),
                          auth: false,
                          loading: state.submitting,
                          onPressed: state.canRedeem
                              ? () => controller.redeem()
                              : null,
                        ),
                    ],
                  ),
                ),
              ],
              if (billing &&
                  !state.packagesUnavailable &&
                  state.packages.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  context.tr('Buy a package', 'ပက်ကေ့ချ် ဝယ်ယူရန်'),
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'Paid featured packages are optional alternatives to points.',
                    'ပိုက်ဆံဖြင့် ထိပ်တင်ရန် ပက်ကေ့ချ်များသည် ပွိုင့်အစား ရွေးချယ်နိုင်သည်။',
                  ),
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 8),
                for (final package in state.packages)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _PackageRow(
                      package: package,
                      busy:
                          state.submitting &&
                          state.submittingPackageId == package.id,
                      enabled: !state.submitting,
                      onChoose: () async {
                        final order = await controller.buyPackage(package);
                        if (order != null && context.mounted) {
                          Navigator.of(context).maybePop();
                          if (parentContext.mounted) {
                            GoRouter.of(
                              parentContext,
                            ).push('/profile/orders/${order.id}');
                          }
                        }
                      },
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ListingMiniCard extends StatelessWidget {
  const _ListingMiniCard({required this.listing});
  final MyListing listing;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final price = listing.priceDisplay?.isNotEmpty == true
        ? listing.priceDisplay!
        : listing.priceTypeLabel ?? '';
    final fallback = Container(
      color: palette.line,
      child: Icon(LucideIcons.image, color: palette.muted),
    );
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox.square(
            dimension: 72,
            child: listing.coverThumb == null
                ? fallback
                : CachedNetworkImage(
                    imageUrl: listing.coverThumb!,
                    fit: BoxFit.cover,
                    errorListener: (_) {},
                    errorWidget: (_, _, _) => fallback,
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                listing.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (price.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  price,
                  style: TextStyle(
                    color: palette.brand,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              if (listing.isFeatured && listing.featuredUntil != null) ...[
                const SizedBox(height: 3),
                Text(
                  context
                      .tr('Featured until :date', ':date အထိ ထိပ်တင်ထားသည်')
                      .replaceAll(
                        ':date',
                        formatYangon(
                          listing.featuredUntil,
                          pattern: 'd MMM yyyy, HH:mm',
                        ),
                      ),
                  style: TextStyle(color: palette.warning, fontSize: 11.5),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PackageRow extends StatelessWidget {
  const _PackageRow({
    required this.package,
    required this.busy,
    required this.enabled,
    required this.onChoose,
  });
  final FeaturedPackage package;
  final bool busy;
  final bool enabled;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return GlassPanel(
      radius: 18,
      blur: 16,
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  package.name,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${package.priceDisplay} · ${context.tr('${package.durationDays} days', 'ရက် ${package.durationDays}', '${package.durationDays} 天')}',
                  style: TextStyle(color: palette.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 104,
            child: GlassSecondaryButton(
              label: context.tr('Choose', 'ရွေးချယ်ရန်'),
              minHeight: 40,
              loading: busy,
              onPressed: enabled ? onChoose : null,
            ),
          ),
        ],
      ),
    );
  }
}
