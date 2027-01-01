import 'package:sone_see_yar/shared/widgets/thumbnail_size.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/taps.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_chip.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../domain/entities/my_listing.dart';

class MyListingCard extends StatelessWidget {
  const MyListingCard({
    super.key,
    required this.listing,
    this.pendingAction,
    this.onTap,
    this.onEdit,
    this.onRetryPublish,
    this.onMarkSold,
    this.onHide,
    this.onShowAgain,
    this.onFeature,
    this.onDelete,
  });

  final MyListing listing;
  final String? pendingAction;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onRetryPublish;
  final VoidCallback? onMarkSold;
  final VoidCallback? onHide;
  final VoidCallback? onShowAgain;
  final VoidCallback? onFeature;
  final VoidCallback? onDelete;

  bool get _busy => pendingAction != null;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final statusChip = _statusChip(context);
    final price = listing.priceDisplay?.isNotEmpty == true
        ? listing.priceDisplay!
        : listing.priceTypeLabel ?? '';
    final meta = [
      if (listing.categoryName != null && listing.categoryName!.isNotEmpty)
        context.trTerm(listing.categoryName!),
      if ((listing.townshipName ?? listing.locationLabel)
          case final String place when place.isNotEmpty)
        place,
    ].join(' · ');
    final canOpen =
        listing.status == MyListingStatus.active ||
        listing.status == MyListingStatus.sold;
    return Semantics(
      button: canOpen && onTap != null,
      label: listing.title,
      child: GlassPanel(
        radius: 20,
        blur: 18,
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: canOpen && onTap != null ? tap(onTap!) : null,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      width: 92,
                      height: 92,
                      child: listing.coverThumb == null
                          ? Container(
                              color: palette.isDark
                                  ? const Color(0xff24344d)
                                  : const Color(0xffe7efff),
                              alignment: Alignment.center,
                              child: Icon(
                                LucideIcons.image,
                                size: 28,
                                color: palette.muted.withValues(alpha: 0.6),
                              ),
                            )
                          : CachedNetworkImage(
                              memCacheWidth: thumbnailWidth(context, 92),
                              imageUrl: listing.coverThumb!,
                              fit: BoxFit.cover,
                              errorListener: (_) {},
                              errorWidget: (_, _, _) =>
                                  Icon(LucideIcons.image, color: palette.muted),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                listing.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                  height: 1.35,
                                ),
                              ),
                            ),
                            if (listing.isPublishing) ...[
                              const SizedBox(width: 8),
                              SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: palette.brand,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        statusChip,
                        if (listing.isPublishing) ...[
                          const SizedBox(height: 5),
                          Text(
                            context
                                .tr(
                                  'Processing photos: :ready of :total',
                                  'ဓာတ်ပုံ ပြုပြင်နေသည်- :ready / :total',
                                )
                                .replaceAll(
                                  ':ready',
                                  '${listing.publishing!.photosReady}',
                                )
                                .replaceAll(
                                  ':total',
                                  '${listing.publishing!.photosTotal}',
                                ),
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                        if (price.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            price,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.brand,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        if (meta.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_infoLine(context) case final Widget info) ...[
              const SizedBox(height: 9),
              info,
            ],
            if (_hasActions) ...[
              const SizedBox(height: 4),
              if (_busy)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: palette.brand,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        pendingAction == 'hide'
                            ? context.tr('Hiding…', 'ဖျောက်နေသည်…')
                            : pendingAction == 'delete'
                            ? context.tr('Deleting…', 'ဖျက်နေသည်…')
                            : pendingAction == 'mark_sold'
                            ? context.tr('Updating…', 'မွမ်းမံနေသည်…')
                            : context.tr('Working…', 'လုပ်ဆောင်နေသည်…'),
                        style: TextStyle(color: palette.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              Wrap(
                spacing: 4,
                runSpacing: 2,
                children: [
                  if (listing.can.edit && onEdit != null)
                    _action(context, context.tr('Edit', 'ပြင်ရန်'), onEdit),
                  if (listing.can.publish && onRetryPublish != null)
                    _action(
                      context,
                      context.tr('Retry publish', 'ပြန်တင်ရန်'),
                      onRetryPublish,
                    ),
                  if (listing.can.markSold && onMarkSold != null)
                    _action(
                      context,
                      context.tr('Sold Out', 'ရောင်းပြီးအဖြစ် မှတ်ရန်', '已售出'),
                      onMarkSold,
                    ),
                  if (listing.can.deactivate && onHide != null)
                    _action(context, context.tr('Hide', 'ဖျောက်ရန်'), onHide),
                  if (listing.can.activate && onShowAgain != null)
                    _action(
                      context,
                      context.tr('Show again', 'ပြန်ပြရန်'),
                      onShowAgain,
                    ),
                  if (listing.can.feature && onFeature != null)
                    _action(
                      context,
                      context.tr('Feature', 'ထိပ်တင်ရန်'),
                      onFeature,
                    ),
                  if (listing.can.delete && onDelete != null)
                    _action(
                      context,
                      context.tr('Delete', 'ဖျက်ရန်'),
                      onDelete,
                      destructive: true,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool get _hasActions =>
      (listing.can.edit && onEdit != null) ||
      (listing.can.publish && onRetryPublish != null) ||
      (listing.can.markSold && onMarkSold != null) ||
      (listing.can.deactivate && onHide != null) ||
      (listing.can.activate && onShowAgain != null) ||
      (listing.can.feature && onFeature != null) ||
      (listing.can.delete && onDelete != null);

  Widget _action(
    BuildContext context,
    String label,
    VoidCallback? callback, {
    bool destructive = false,
  }) {
    final palette = AppPalette.of(context);
    return GlassTextButton(
      label: label,
      color: destructive ? palette.destructive : palette.brand,
      onPressed: _busy || callback == null ? null : callback,
    );
  }

  Widget _statusChip(BuildContext context) {
    final publishing = listing.publishing;
    if (publishing != null && publishing.isProcessing) {
      return GlassChip(
        label: context.tr('Publishing…', 'တင်နေသည်…'),
        variant: GlassChipVariant.brand,
        dot: true,
      );
    }
    if (publishing != null && publishing.isFailed) {
      return GlassChip(
        label: context.tr('Publish failed', 'တင်၍ မရပါ'),
        variant: GlassChipVariant.danger,
      );
    }
    final label = listing.statusLabel.isNotEmpty
        ? listing.statusLabel
        : switch (listing.status) {
            MyListingStatus.active => context.tr('Active', 'လက်ရှိ'),
            MyListingStatus.expired => context.tr('Expired', 'သက်တမ်းကုန်'),
            MyListingStatus.sold => context.tr('Sold', 'ရောင်းပြီး'),
            MyListingStatus.inactive => context.tr('Hidden', 'ဖျောက်ထား'),
            MyListingStatus.removed => context.tr('Removed', 'ပယ်ဖျက်'),
            MyListingStatus.unknown => context.tr(
              'Processing',
              'လုပ်ဆောင်နေသည်',
            ),
          };
    final variant = switch (listing.status) {
      MyListingStatus.active => GlassChipVariant.success,
      MyListingStatus.removed => GlassChipVariant.danger,
      MyListingStatus.expired => GlassChipVariant.warning,
      _ => GlassChipVariant.neutral,
    };
    return GlassChip(label: label, variant: variant);
  }

  Widget? _infoLine(BuildContext context) {
    final palette = AppPalette.of(context);
    if (listing.isPublishing) return null;
    if (listing.publishing?.isFailed == true) {
      final message = listing.publishing?.message;
      if (message == null || message.isEmpty) return null;
      return Text(
        message,
        style: TextStyle(
          color: palette.isDark ? const Color(0xffffbaba) : palette.authError,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          height: 1.4,
        ),
      );
    }
    if (listing.status == MyListingStatus.removed &&
        listing.statusReason?.isNotEmpty == true) {
      return Text(
        listing.statusReason!,
        style: TextStyle(
          color: palette.isDark ? const Color(0xffffbaba) : palette.authError,
          fontSize: 12,
          height: 1.4,
        ),
      );
    }
    if (listing.isFeatured && listing.featuredUntil != null) {
      return Row(
        children: [
          Icon(LucideIcons.sparkles, size: 14, color: palette.warning),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              context
                  .tr('Featured until :date', ':date အထိ ထိပ်တင်ထားသည်')
                  .replaceAll(
                    ':date',
                    formatYangon(
                      listing.featuredUntil,
                      pattern: 'd MMM yyyy, HH:mm',
                    ),
                  ),
              style: TextStyle(
                color: palette.warning,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    }
    if (listing.status == MyListingStatus.sold && listing.soldAt != null) {
      return Text(
        context
            .tr('Sold on :date', ':date တွင် ရောင်းပြီး')
            .replaceAll(
              ':date',
              formatYangon(listing.soldAt, pattern: 'd MMM yyyy'),
            ),
        style: TextStyle(
          color: palette.muted,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      );
    }
    return null;
  }
}
