import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../profile/presentation/widgets/profile_shell.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../application/controllers/orders_controller.dart';
import '../widgets/order_card.dart';

class OrdersPage extends ConsumerWidget {
  const OrdersPage({super.key, this.title});
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final billing = ref.watch(billingEnabledProvider);
    final heading = context.tr('My orders', 'ကျွန်ုပ်၏ အော်ဒါများ');
    if (!billing) {
      return ProfileSubPageScaffold(
        title: heading,
        child: ProfileContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 130),
            children: [
              GlassPanel(
                radius: 24,
                blur: 22,
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    Icon(
                      LucideIcons.receiptText,
                      size: 32,
                      color: palette.brand,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.tr(
                        'Orders are not available right now.',
                        'အော်ဒါများကို ယခုအချိန်တွင် မရနိုင်ပါ။',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GlassSecondaryButton(
                      label: context.tr('Back to profile', 'ပရိုဖိုင်သို့ ပြန်ရန်'),
                      onPressed: () => context.go('/profile'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    final filter = ref.watch(ordersFilterProvider);
    final state = ref.watch(ordersControllerProvider(filter));
    final filters = <({String? value, String label})>[
      (value: null, label: context.tr('All', 'အားလုံး')),
      (
        value: 'awaiting_payment',
        label: context.tr('Awaiting payment', 'ငွေပေးချေရန်စောင့်ဆိုင်း'),
      ),
      (
        value: 'under_review',
        label: context.tr('Under review', 'စစ်ဆေးနေသည်'),
      ),
      (value: 'paid', label: context.tr('Paid', 'ပေးချေပြီး')),
      (value: 'rejected', label: context.tr('Rejected', 'ငြင်းပယ်ခံရ')),
      (value: 'cancelled', label: context.tr('Cancelled', 'ပယ်ဖျက်ပြီး')),
    ];
    return ProfileSubPageScaffold(
      title: heading,
      child: ProfileContentWidth(
        child: Column(
          children: [
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                children: [
                  for (final item in filters)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _FilterChip(
                        label: item.label,
                        selected: filter == item.value,
                        onTap: () => ref
                            .read(ordersFilterProvider.notifier)
                            .select(item.value),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification.metrics.pixels >=
                      notification.metrics.maxScrollExtent - 320) {
                    ref
                        .read(ordersControllerProvider(filter).notifier)
                        .loadMore();
                  }
                  return false;
                },
                child: RefreshIndicator(
                  onRefresh: () => ref
                      .read(ordersControllerProvider(filter).notifier)
                      .refresh(),
                  child: state.when(
                    loading: () => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
                      children: const [
                        GlassLoading(cards: 4, cardHeight: 100),
                      ],
                    ),
                    error: (error, _) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 130),
                      children: [
                        GlassErrorState(
                          error: error,
                          message: context.tr(
                            'Could not load orders. Check your connection.',
                            'အော်ဒါများကို မရယူနိုင်ပါ။ အင်တာနက်စစ်ပါ။',
                          ),
                          onRetry: () => ref.invalidate(
                            ordersControllerProvider(filter),
                          ),
                        ),
                      ],
                    ),
                    data: (page) {
                      if (page.disabled) {
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 130),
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
                        );
                      }
                      if (page.items.isEmpty) {
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 130),
                          children: [
                            GlassEmptyState(
                              icon: LucideIcons.receiptText,
                              title: context.tr(
                                'You have no orders yet.',
                                'အော်ဒါ မရှိသေးပါ။',
                              ),
                            ),
                          ],
                        );
                      }
                      return ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 130),
                        itemCount:
                            page.items.length +
                            (page.loadingMore
                                ? 1
                                : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          if (index >= page.items.length) {
                            return Padding(
                              padding: const EdgeInsets.all(12),
                              child: Center(
                                child: SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: palette.brand,
                                  ),
                                ),
                              ),
                            );
                          }
                          final order = page.items[index];
                          return OrderCard(
                            order: order,
                            onTap: () async {
                              await context.push('/profile/orders/${order.id}');
                              ref.invalidate(ordersControllerProvider(filter));
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
            if (state.value?.loadMoreError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: GlassBanner(
                  tone: GlassBannerTone.error,
                  message: context.tr(
                    'Could not load more orders.',
                    'နောက်ထပ်အော်ဒါများကို မရယူနိုင်ပါ။',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: selected ? palette.activePill : palette.soft,
            border: Border.all(
              color: selected ? palette.brand : palette.line,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? palette.brand : palette.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
