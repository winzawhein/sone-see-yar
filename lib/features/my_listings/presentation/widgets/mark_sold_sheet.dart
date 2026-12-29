import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_field.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_sheet.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../application/controllers/my_listings_controller.dart';
import '../../domain/entities/my_listing.dart';

Future<void> showMarkSoldSheet(BuildContext context, MyListing listing) =>
    showProductSoldSheet(context, (id: listing.id, title: listing.title));

Future<void> showProductSoldSheet(
  BuildContext context,
  ({String id, String title}) listing,
) {
  return showGlassBottomSheet<void>(
    context: context,
    title: context.tr('Sold Out', 'ရောင်းပြီးအဖြစ် မှတ်ရန်', '已售出'),
    builder: (_) => _MarkSoldSheet(listing: listing, parentContext: context),
  );
}

class _MarkSoldSheet extends ConsumerStatefulWidget {
  const _MarkSoldSheet({required this.listing, required this.parentContext});
  final ({String id, String title}) listing;
  final BuildContext parentContext;

  @override
  ConsumerState<_MarkSoldSheet> createState() => _MarkSoldSheetState();
}

class _MarkSoldSheetState extends ConsumerState<_MarkSoldSheet> {
  final TextEditingController _buyerSearch = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(listingActionControllerProvider.notifier)
            .loadBuyerConversations(widget.listing.id);
      }
    });
  }

  @override
  void dispose() {
    _buyerSearch.dispose();
    super.dispose();
  }

  Future<void> _markOutside() async {
    final confirmed = await showGlassDialog(
      context: context,
      title: context.tr(
        'Mark this listing as sold?',
        'ဤကြော်ငြာကို ရောင်းပြီးအဖြစ် မှတ်မည်လား။',
      ),
      message: context.tr(
        'This marks the listing as sold outside the app. No points will be awarded.',
        'အက်ပ်ပြင်ပတွင် ရောင်းချခဲ့သည်ဟု မှတ်ပါမည်။ အမှတ်များ ရရှိမည်မဟုတ်ပါ။',
      ),
      confirmLabel: context.tr('Mark sold', 'မှတ်မည်'),
    );
    if (!confirmed || !mounted) return;
    final ok = await ref
        .read(listingActionControllerProvider.notifier)
        .markSold(widget.listing.id);
    if (ok && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _requestBuyer(SellerBuyerConversation buyer) async {
    final confirmed = await showGlassDialog(
      context: context,
      title: context.tr(
        'Request sale confirmation',
        'အရောင်းအတည်ပြုချက် တောင်းရန်',
        '请求确认交易',
      ),
      message: [
        widget.listing.title,
        buyer.buyerName,
        '',
        context.tr(
          'The listing stays active until the buyer confirms in chat.',
          'ဝယ်သူက စကားပြောခန်းတွင် အတည်ပြုမှသာ ရောင်းပြီးအဖြစ် ပြောင်းပါမည်။',
          '买家在聊天中确认前，商品仍在售。',
        ),
      ].join('\n'),
      confirmLabel: context.tr('Send request', 'တောင်းဆိုချက်ပို့ရန်', '发送请求'),
    );
    if (!mounted || !confirmed) return;
    final ok = await ref
        .read(listingActionControllerProvider.notifier)
        .requestSaleConfirmation(
          listingId: widget.listing.id,
          conversationId: buyer.id,
        );
    if (!ok || !mounted) return;
    Navigator.of(context).maybePop();
    if (widget.parentContext.mounted) {
      GoRouter.of(widget.parentContext).push(
        Uri(
          pathSegments: ['', 'chat', buyer.id],
          queryParameters: {'listing_id': widget.listing.id},
        ).toString(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final action = ref.watch(listingActionControllerProvider);
    final chatEnabled = ref.watch(chatEnabledProvider);
    final busy = action.pending.containsKey(widget.listing.id);
    final failure = action.failure;
    final message = failure?.message ?? action.message;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.listing.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.ink,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          if (failure != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassBanner(
                tone: GlassBannerTone.error,
                message:
                    message ??
                    context.tr(
                      'Could not update this listing. Try again.',
                      'ကြော်ငြာကို မွမ်းမံ၍ မရပါ။ ထပ်စမ်းပါ။',
                    ),
              ),
            ),
          GlassPanel(
            radius: 18,
            blur: 16,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr(
                    'Sold outside the app',
                    'အက်ပ်ပြင်ပတွင် ရောင်းချခဲ့သည်',
                  ),
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'Mark the listing sold immediately without a buyer confirmation.',
                    'ဝယ်သူအတည်ပြုချက်မလိုဘဲ ရောင်းပြီးအဖြစ် ချက်ချက်မှတ်ပါ။',
                  ),
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                GlassPrimaryButton(
                  label: context.tr(
                    'Sold outside the app',
                    'အက်ပ်ပြင်ပတွင် ရောင်းချခဲ့သည်',
                  ),
                  auth: false,
                  loading: busy,
                  onPressed: busy ? null : _markOutside,
                ),
              ],
            ),
          ),
          if (chatEnabled) ...[
            const SizedBox(height: 12),
            GlassPanel(
              radius: 18,
              blur: 16,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr(
                      'Request confirmation from a buyer',
                      'ဝယ်သူထံမှ အတည်ပြုချက် တောင်းရန်',
                    ),
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      'The listing stays active until the buyer confirms in chat.',
                      'ဝယ်သူက စကားပြောခန်းတွင် အတည်ပြုသည်အထိ ကြော်ငြာသည် လက်ရှိနေပါမည်။',
                    ),
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (action.loadingBuyers)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: palette.brand,
                          ),
                        ),
                      ),
                    )
                  else if (action.buyers.isEmpty)
                    Text(
                      context.tr(
                        'No buyer conversations found for this listing.',
                        'ဤကြော်ငြာအတွက် ဝယ်သူ စကားပြောမှု မတွေ့ပါ။',
                      ),
                      style: TextStyle(
                        color: palette.muted,
                        fontSize: 12.5,
                        height: 1.5,
                      ),
                    )
                  else ...[
                    GlassField(
                      label: context.tr('Search buyer', 'ဝယ်သူ ရှာရန်'),
                      hintText: context.tr(
                        'Name or phone number',
                        'အမည် သို့မဟုတ် ဖုန်းနံပါတ်',
                        '姓名或手机号',
                      ),
                      leadingIcon: LucideIcons.search,
                      controller: _buyerSearch,
                      textInputAction: TextInputAction.search,
                      topMargin: 0,
                    ),
                    const SizedBox(height: 10),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _buyerSearch,
                      builder: (context, value, _) {
                        final query = value.text.trim().toLowerCase();
                        final buyers = query.isEmpty
                            ? action.buyers
                            : action.buyers
                                  .where(
                                    (buyer) =>
                                        buyer.buyerName.toLowerCase().contains(
                                          query,
                                        ) ||
                                        (buyer.phone?.contains(query) ?? false),
                                  )
                                  .toList();
                        if (buyers.isEmpty) {
                          return Text(
                            context.tr(
                              'No matching buyers.',
                              'ကိုက်ညီသော ဝယ်သူ မတွေ့ပါ။',
                            ),
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 12.5,
                              height: 1.5,
                            ),
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final buyer in buyers)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Icon(
                                      LucideIcons.messageCircle,
                                      size: 18,
                                      color: palette.brand,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        buyer.buyerName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: palette.ink,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 108,
                                      child: GlassSecondaryButton(
                                        label: context.tr(
                                          'Request',
                                          'တောင်းဆိုရန်',
                                        ),
                                        minHeight: 40,
                                        onPressed: busy
                                            ? null
                                            : () => _requestBuyer(buyer),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
