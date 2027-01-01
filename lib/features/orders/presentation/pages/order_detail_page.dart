import 'package:sone_see_yar/core/services/taps.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../../shared/widgets/glass/glass_toast.dart';
import '../../../profile/presentation/utils/profile_copy.dart';
import '../../../profile/presentation/widgets/profile_shell.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../application/controllers/orders_controller.dart';
import '../../domain/entities/order.dart';
import '../widgets/order_card.dart';
import '../widgets/proof_upload_form.dart';

class OrderDetailPage extends ConsumerWidget {
  const OrderDetailPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final billing = ref.watch(billingEnabledProvider);
    if (!billing) {
      return ProfileSubPageScaffold(
        title: context.tr('Order', 'အော်ဒါ'),
        child: ProfileContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 130),
            children: [
              GlassEmptyState(
                icon: LucideIcons.receiptText,
                title: context.tr(
                  'Orders are not available right now.',
                  'အော်ဒါများကို ယခုအချိန်တွင် မရနိုင်ပါ။',
                ),
                ctaLabel: context.tr(
                  'Back to profile',
                  'ပရိုဖိုင်သို့ ပြန်ရန်',
                ),
                onCta: () => context.go('/profile'),
              ),
            ],
          ),
        ),
      );
    }
    final orderAsync = ref.watch(orderDetailControllerProvider(id));
    final action = ref.watch(orderActionProvider(id));

    ref.listen<OrderActionState>(orderActionProvider(id), (previous, next) {
      final failure = next.failure;
      if (failure != null &&
          failure != previous?.failure &&
          failure.kind.name != 'validation') {
        showGlassToast(
          context,
          profileFailureMessage(context, failure),
          tone: GlassBannerTone.error,
        );
        return;
      }
      final message = next.message;
      if (message != null &&
          message != previous?.message &&
          next.failure == null) {
        showGlassToast(context, message, tone: GlassBannerTone.success);
      }
    });

    return orderAsync.when(
      loading: () => ProfileSubPageScaffold(
        title: context.tr('Order', 'အော်ဒါ'),
        child: ProfileContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 130),
            children: const [GlassLoading(cards: 3, cardHeight: 130)],
          ),
        ),
      ),
      error: (error, _) => ProfileSubPageScaffold(
        title: context.tr('Order', 'အော်ဒါ'),
        child: ProfileContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 130),
            children: [
              GlassErrorState(
                error: error,
                message: context.tr(
                  'Could not load this order. It may no longer be available.',
                  'ဤအော်ဒါကို မရယူနိုင်ပါ။ မရနိုင်တော့ပါ။',
                ),
                onRetry: () =>
                    ref.invalidate(orderDetailControllerProvider(id)),
              ),
            ],
          ),
        ),
      ),
      data: (order) => ProfileSubPageScaffold(
        title: order.orderNo,
        trailing: OrderStatusChip(order: order),
        child: ProfileContentWidth(
          child: RefreshIndicator(
            onRefresh: () =>
                ref.read(orderDetailControllerProvider(id).notifier).refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
              children: [
                _SummaryCard(order: order),
                if (_statusBanner(context, order) case final Widget banner) ...[
                  const SizedBox(height: 12),
                  banner,
                ],
                if (order.proofImageUrl != null) ...[
                  const SizedBox(height: 12),
                  _SubmittedProof(order: order),
                ],
                if (order.can.uploadProof) ...[
                  const SizedBox(height: 12),
                  _PaymentInstructions(order: order),
                  const SizedBox(height: 12),
                  GlassPanel(
                    radius: 22,
                    blur: 20,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.tr(
                            'Send payment proof',
                            'ငွေပေးချေမှု အထောက်အထား ပို့ရန်',
                          ),
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ProofUploadForm(order: order),
                      ],
                    ),
                  ),
                ],
                if (order.can.cancel) ...[
                  const SizedBox(height: 12),
                  GlassPrimaryButton(
                    label: context.tr('Cancel order', 'အော်ဒါ ပယ်ဖျက်ရန်'),
                    destructive: true,
                    loading: action.isPending('cancel'),
                    onPressed: action.isPending('cancel')
                        ? null
                        : () => _cancelOrder(context, ref, order),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget? _statusBanner(BuildContext context, Order order) {
    return switch (order.status) {
      OrderStatus.underReview => GlassBanner(
        tone: GlassBannerTone.info,
        message: context.tr(
          'We are reviewing your payment proof.',
          'သင့်ငွေပေးချေမှု အထောက်အထားကို စစ်ဆေးနေပါသည်။',
        ),
      ),
      OrderStatus.paid => GlassBanner(
        tone: GlassBannerTone.success,
        message: context.tr(
          'Payment approved. Your featured period is active.',
          'ငွေပေးချေမှု အတည်ပြုပြီးပါပြီ။ သင့်ထိပ်တင်ကာလ စတင်ပါပြီ။',
        ),
      ),
      OrderStatus.rejected => GlassBanner(
        tone: GlassBannerTone.error,
        message: order.rejectionReason?.isNotEmpty == true
            ? context
                  .tr(
                    'Payment rejected: :reason',
                    'ငွေပေးချေမှု ငြင်းပယ်- :reason',
                  )
                  .replaceAll(':reason', order.rejectionReason!)
            : context.tr('Payment rejected.', 'ငွေပေးချေမှု ငြင်းပယ်ခံရပါသည်။'),
      ),
      OrderStatus.cancelled => GlassBanner(
        tone: GlassBannerTone.warning,
        message: context.tr(
          'This order was cancelled.',
          'ဤအော်ဒါကို ပယ်ဖျက်ခဲ့ပါသည်။',
        ),
      ),
      _ => null,
    };
  }

  Future<void> _cancelOrder(
    BuildContext context,
    WidgetRef ref,
    Order order,
  ) async {
    final confirmed = await showGlassDialog(
      context: context,
      title: context.tr('Cancel this order?', 'ဤအော်ဒါကို ပယ်ဖျက်မည်လား။'),
      message: context.tr(
        'The order will be cancelled and cannot be resumed.',
        'အော်ဒါကို ပယ်ဖျက်မည်ဖြစ်ပြီး ပြန်စ၍ မရနိုင်ပါ။',
      ),
      confirmLabel: context.tr('Cancel order', 'ပယ်ဖျက်ရန်'),
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(orderDetailControllerProvider(order.id).notifier).cancel();
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return GlassPanel(
      radius: 24,
      blur: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.typeLabel,
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              OrderStatusChip(order: order),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            order.itemName,
            style: TextStyle(
              color: palette.ink,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          if (order.listing != null && order.listing!.title.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              order.listing!.title,
              style: TextStyle(color: palette.muted, fontSize: 13),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            order.amountDisplay,
            style: TextStyle(
              color: palette.brand,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (order.createdAt != null) ...[
            const SizedBox(height: 6),
            Text(
              formatYangon(order.createdAt, pattern: 'd MMM yyyy, HH:mm'),
              style: TextStyle(color: palette.muted, fontSize: 12),
            ),
          ],
          if (order.status == OrderStatus.awaitingPayment &&
              order.payBefore != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(LucideIcons.clock, size: 14, color: palette.warning),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    context
                        .tr('Pay before :date', ':date မတိုင်မီ ပေးချေပါ')
                        .replaceAll(
                          ':date',
                          formatYangon(
                            order.payBefore,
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
            ),
          ],
        ],
      ),
    );
  }
}

class _SubmittedProof extends StatelessWidget {
  const _SubmittedProof({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return GlassPanel(
      radius: 22,
      blur: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('Your payment proof', 'သင့်ငွေပေးချေမှု အထောက်အထား'),
            style: TextStyle(
              color: palette.ink,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          _MetaRow(
            label: context.tr('Payment method', 'ငွေပေးချေမှုနည်းလမ်း'),
            value: order.paymentMethod?.name ?? '—',
          ),
          _MetaRow(
            label: context.tr('Transaction ID', 'ငွေလွှဲအမှတ်'),
            value: order.transactionRef ?? '—',
          ),
          _MetaRow(
            label: context.tr('Paid amount', 'ပေးချေသော ပမာဏ'),
            value:
                order.paidAmountDisplay ??
                (order.paidAmount != null
                    ? '${formatCount(order.paidAmount!)} MMK'
                    : '—'),
          ),
          const SizedBox(height: 10),
          _ProofImage(url: order.proofImageUrl!),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(color: palette.muted, fontSize: 12.5),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: palette.ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProofImage extends ConsumerWidget {
  const _ProofImage({required this.url});
  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final provider = privateProofImageProvider(url);
    final image = ref.watch(provider);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: image.when(
        loading: () => Container(
          height: 150,
          color: palette.line.withValues(alpha: 0.4),
          alignment: Alignment.center,
          child: SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: palette.brand,
            ),
          ),
        ),
        error: (_, _) => Container(
          padding: const EdgeInsets.all(16),
          color: palette.destructiveSoft,
          child: Column(
            children: [
              Text(
                context.tr(
                  'Could not load the proof image.',
                  'အထောက်အထားပုံကို မရယူနိုင်ပါ။',
                ),
                style: TextStyle(
                  color: palette.isDark
                      ? const Color(0xffffbaba)
                      : palette.authError,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 6),
              GlassTextButton(
                label: context.tr('Retry', 'ထပ်စမ်း'),
                onPressed: () => ref.invalidate(provider),
              ),
            ],
          ),
        ),
        data: (bytes) => Semantics(
          image: true,
          label: context.tr('Payment proof', 'ငွေပေးချေမှု အထောက်အထား'),
          child: GestureDetector(
            onTap: tap(() => _showProofViewer(context, bytes)),
            child: Stack(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: Image.memory(bytes, fit: BoxFit.contain),
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0x99111c34),
                      border: Border.all(color: palette.rim),
                    ),
                    child: const Icon(
                      LucideIcons.expand,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showProofViewer(BuildContext context, Uint8List bytes) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (dialogContext, _, _) => SafeArea(
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: Image.memory(bytes, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              right: 14,
              top: 10,
              child: GlassIconButton(
                icon: LucideIcons.x,
                semanticLabel: MaterialLocalizations.of(dialogContext)
                    .closeButtonTooltip,
                onTap: () => Navigator.of(dialogContext).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentInstructions extends StatelessWidget {
  const _PaymentInstructions({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return GlassPanel(
      radius: 22,
      blur: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('How to pay', 'ငွေပေးချေနည်း'),
            style: TextStyle(
              color: palette.ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context
                .tr(
                  'Transfer the exact amount and include :order_no in the transfer note.',
                  'ငွေပမာဏအတိအကျ လွှဲပြီး ငွေလွှဲမှတ်တမ်းတွင် :order_no ထည့်ပါ။',
                )
                .replaceAll(':order_no', order.orderNo),
            style: TextStyle(color: palette.muted, fontSize: 12.5, height: 1.5),
          ),
          const SizedBox(height: 10),
          if (order.paymentMethods.isEmpty)
            GlassBanner(
              tone: GlassBannerTone.warning,
              message: context.tr(
                'No payment methods are available right now.',
                'ယခုအချိန်တွင် ငွေပေးချေမှုနည်းလမ်း မရှိသေးပါ။',
              ),
            )
          else
            for (final method in order.paymentMethods)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: _PaymentMethodCard(method: method),
              ),
        ],
      ),
    );
  }
}

class _PaymentMethodCard extends StatelessWidget {
  const _PaymentMethodCard({required this.method});
  final PaymentMethod method;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.isDark
            ? const Color(0x14ffffff)
            : const Color(0x99ffffff),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (method.logoUrl != null && method.logoUrl!.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(
                    imageUrl: method.logoUrl!,
                    width: 28,
                    height: 28,
                    fit: BoxFit.cover,
                    errorListener: (_) {},
                    errorWidget: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  method.name,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (method.accountName != null && method.accountName!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              method.accountName!,
              style: TextStyle(color: palette.muted, fontSize: 12.5),
            ),
          ],
          if (method.accountNumber != null &&
              method.accountNumber!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: SelectableText(
                    method.accountNumber!,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: context.tr(
                    'Copy account number',
                    'အကောင့်နံပါတ် ကူးယူရန်',
                  ),
                  child: IconButton(
                    tooltip: context.tr('Copy', 'ကူးယူရန်'),
                    icon: Icon(
                      LucideIcons.copy,
                      size: 17,
                      color: palette.brand,
                    ),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: method.accountNumber!),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(context.tr('Copied', 'ကူးယူပြီး')),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
          if (method.instructions != null &&
              method.instructions!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              method.instructions!,
              style: TextStyle(
                color: palette.muted,
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
