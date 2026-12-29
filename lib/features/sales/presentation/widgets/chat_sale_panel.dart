import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/taps.dart';
import '../../../../core/storage/snapshots.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/models/payload.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_sheet.dart';
import '../../../../shared/widgets/glass_skeleton.dart';
import '../../../chat/application/controllers/chat_controller.dart';
import '../../application/controllers/chat_sale_controller.dart';
import '../../domain/entities/chat_sale.dart';

class ChatSalePanel extends ConsumerWidget {
  const ChatSalePanel({
    super.key,
    required this.chat,
    required this.details,
    this.scope,
    this.initialListing,
  });
  final Object? scope;
  final String? initialListing;
  final String chat;
  final Fields details;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = conversationItems(details);
    if (items.isEmpty) return const SizedBox.shrink();
    final selected =
        ref.watch(selectedSaleProvider(scope ?? chat)) ?? initialListing;
    final missing = selected != null && !items.any((i) => i.id == selected);
    final item = items.length == 1 && !missing
        ? items.first
        : items.where((i) => i.id == selected).firstOrNull;
    final label = context.tr('Purchase & sale', 'အဝယ်နှင့် အရောင်း', '买卖确认');
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (items.length > 1 || missing || items.first.role != null)
            PressScale(
              onTap: () async {
                final id = await showGlassBottomSheet<String>(
                  context: context,
                  title: label,
                  builder: (ctx) =>
                      _ProductChoices(items: items, selected: selected),
                );
                if (context.mounted && id != null) {
                  ref
                      .read(selectedSaleProvider(scope ?? chat).notifier)
                      .select(id);
                }
              },
              child: GlassPanel(
                radius: 16,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.shoppingBag,
                      size: 18,
                      color: palette.brand,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item?.title ??
                            context.tr(
                              'Choose product',
                              'ပစ္စည်းရွေးရန်',
                              '选择商品',
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      context.tr('Choose', 'ရွေးရန်'),
                      style: TextStyle(color: palette.brand, fontSize: 12),
                    ),
                    Icon(Icons.expand_more, color: palette.brand),
                  ],
                ),
              ),
            ),
          if (item != null)
            _SaleStatus(key: ValueKey(item.id), chat: chat, item: item),
        ],
      ),
    );
  }
}

class _SaleStatus extends ConsumerWidget {
  const _SaleStatus({super.key, required this.chat, required this.item});
  final String chat;
  final SaleItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = chatSaleProvider((chat: chat, listing: item.id));
    final online = ref.watch(onlineProvider.select((a) => a.value != false));
    final palette = AppPalette.of(context);
    if (!online) return const SizedBox.shrink();
    ref.listen(threadProvider(chat), (before, after) {
      if (after is AsyncData &&
          before != null &&
          after.value?.saved == false &&
          !ref.read(provider).isLoading) {
        ref.invalidate(provider);
      }
    });
    final status = ref.watch(provider);
    if (status.hasError) {
      return TextButton.icon(
        icon: const Icon(Icons.refresh, size: 17),
        onPressed: tap(() => ref.invalidate(provider)),
        label: Text(
          context.tr(
            'Retry sale status',
            'အရောင်းအဝယ်အခြေအနေ ပြန်စစ်ရန်',
            '重新查询交易状态',
          ),
        ),
      );
    }
    final sale = status.value;
    if (sale == null) return const GlassSkeleton(height: 42, rows: 1);
    if (sale.phase == SalePhase.unavailable) return const SizedBox.shrink();
    final done = sale.phase == SalePhase.confirmed;
    if (done || sale.phase == SalePhase.pending) {
      final text = done
          ? context.tr(
              'Purchase confirmed',
              'အရောင်းအဝယ် အတည်ပြုပြီးပါပြီ',
              '交易已确认',
            )
          : context.tr(
              'Awaiting buyer confirmation',
              'ဝယ်သူ အတည်ပြုရန် စောင့်နေသည်',
              '等待买家确认',
            );
      final color = done ? palette.success : palette.brand;
      return GlassPanel(
        radius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(
              done ? LucideIcons.circleCheck : LucideIcons.clock,
              size: 18,
              color: color,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (done && (sale.points ?? 0) > 0)
              Text(
                '+${sale.points} ${context.tr('points', 'မှတ်', '积分')}',
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
              ),
          ],
        ),
      );
    }
    final buyer = sale.phase == SalePhase.confirm;
    final label = buyer
        ? context.tr('Confirm purchase', 'ဝယ်ယူပြီးကြောင်း အတည်ပြုရန်')
        : context.tr(
            'Request sale confirmation',
            'ရောင်းချမှု အတည်ပြုချက်တောင်းရန်',
          );
    return GlassPrimaryButton(
      auth: false,
      minHeight: 44,
      loading: status.isLoading,
      label: label,
      icon: buyer ? LucideIcons.shoppingBag : LucideIcons.handshake,
      onPressed: status.isLoading
          ? null
          : () async {
              final message = buyer
                  ? context.tr(
                      'Only confirm if you bought this item. It will be marked sold and both accounts will receive points once.',
                      'ဤပစ္စည်းကို ဝယ်ယူပြီးမှသာ အတည်ပြုပါ။ ရောင်းပြီးအဖြစ် သတ်မှတ်ပြီး နှစ်ဖက်စလုံး အမှတ်တစ်ကြိမ်စီ ရပါမည်။',
                      '仅在已购买此商品后确认。商品将标记为已售，双方均可获得一次积分。',
                    )
                  : context.tr(
                      'Ask the buyer to confirm this sale. The listing stays active until they confirm.',
                      'ဝယ်သူထံ အတည်ပြုချက်တောင်းပါမည်။ ဝယ်သူ အတည်မပြုမချင်း ကြော်ငြာကို ဆက်လက်ပြသထားပါမည်။',
                      '请求买家确认交易。确认前商品仍在售。',
                    );
              final ok = await showGlassDialog(
                context: context,
                title: label,
                message: [item.title, ?item.price, '', message].join('\n'),
                confirmLabel: buyer
                    ? context.tr('Confirm', 'အတည်ပြုရန်')
                    : context.tr('Request', 'တောင်းရန်'),
                cancelLabel: context.tr('Cancel', 'မလုပ်တော့ပါ'),
              );
              if (!ok ||
                  !context.mounted ||
                  ref.read(onlineProvider).value == false) {
                return;
              }
              await ref.read(provider.notifier).submit(sale.phase);
            },
    );
  }
}

class _ProductChoices extends StatelessWidget {
  const _ProductChoices({required this.items, required this.selected});
  final List<SaleItem> items;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<SaleItem>>{};
    for (final item in items) {
      final group = switch (item.role) {
        'buyer' => context.tr('Buying', 'ဝယ်ယူမှုများ', '买入'),
        'seller' => context.tr('Selling', 'ရောင်းချမှုများ', '卖出'),
        _ => context.tr('Products', 'ပစ္စည်းများ', '商品'),
      };
      (groups[group] ??= []).add(item);
    }
    return ListView(
      shrinkWrap: true,
      children: [
        for (final group in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Text(
              '${group.key} (${group.value.length})',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          for (final item in group.value)
            ListTile(
              leading: const Icon(LucideIcons.package),
              title: Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                [
                  ?item.price,
                  if (item.sold) context.tr('Sold', 'ရောင်းပြီး', '已售'),
                ].join(' · '),
              ),
              trailing: item.id == selected
                  ? const Icon(Icons.check_circle)
                  : const Icon(Icons.chevron_right),
              onTap: tap(() => Navigator.pop(context, item.id)),
            ),
        ],
      ],
    );
  }
}
