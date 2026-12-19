import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/taps.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_chip.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../domain/entities/order.dart';

GlassChipVariant orderStatusVariant(OrderStatus status) => switch (status) {
  OrderStatus.awaitingPayment => GlassChipVariant.warning,
  OrderStatus.underReview => GlassChipVariant.brand,
  OrderStatus.paid => GlassChipVariant.success,
  OrderStatus.rejected => GlassChipVariant.danger,
  OrderStatus.cancelled || OrderStatus.unknown => GlassChipVariant.neutral,
};

String orderStatusLabel(BuildContext context, Order order) {
  if (order.statusLabel.isNotEmpty) return order.statusLabel;
  return switch (order.status) {
    OrderStatus.awaitingPayment =>
      context.tr('Awaiting payment', 'ငွေပေးချေရန်စောင့်ဆိုင်း'),
    OrderStatus.underReview =>
      context.tr('Under review', 'စစ်ဆေးနေသည်'),
    OrderStatus.paid => context.tr('Paid', 'ပေးချေပြီး'),
    OrderStatus.rejected => context.tr('Rejected', 'ငြင်းပယ်ခံရ'),
    OrderStatus.cancelled => context.tr('Cancelled', 'ပယ်ဖျက်ပြီး'),
    OrderStatus.unknown => context.tr('Order', 'အော်ဒါ'),
  };
}

class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) => GlassChip(
    label: orderStatusLabel(context, order),
    variant: orderStatusVariant(order.status),
  );
}

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, this.onTap});
  final Order order;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final title = order.listing?.title;
    return Semantics(
      button: onTap != null,
      label: order.orderNo,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null ? null : tap(onTap!),
        child: GlassPanel(
          radius: 20,
          blur: 18,
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.itemName.isNotEmpty
                          ? order.itemName
                          : context.tr('Order', 'အော်ဒါ'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    if (title != null && title.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.muted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 5),
                    Text(
                      '${order.orderNo} · ${formatYangon(order.createdAt)}',
                      style: TextStyle(
                        color: palette.muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (order.amountDisplay.isNotEmpty)
                    Text(
                      order.amountDisplay,
                      style: TextStyle(
                        color: palette.brand,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  const SizedBox(height: 6),
                  OrderStatusChip(order: order),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OrderEmptyHint extends StatelessWidget {
  const OrderEmptyHint({super.key});
  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(LucideIcons.receiptText, size: 28, color: palette.brand),
        const SizedBox(height: 8),
        Text(
          context.tr('You have no orders yet.', 'အော်ဒါ မရှိသေးပါ။'),
          style: TextStyle(color: palette.ink, fontSize: 14),
        ),
      ],
    );
  }
}
