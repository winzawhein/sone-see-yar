import 'package:sone_see_yar/core/services/taps.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_chip.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../profile/presentation/widgets/profile_shell.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../application/controllers/dashboard_controller.dart';
import '../../domain/entities/dashboard.dart';
import '../widgets/bar_chart.dart';
import '../widgets/stat_tile.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key, this.title});
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardControllerProvider);
    return ProfileSubPageScaffold(
      title: context.tr('Seller dashboard', 'ရောင်းသူ ဒက်ရှ်ဘုတ်'),
      trailing: GlassIconButton(
        icon: LucideIcons.refreshCw,
        semanticLabel: context.tr('Refresh', 'ပြန်လည်ရယူရန်'),
        onTap: () => ref.invalidate(dashboardControllerProvider),
      ),
      child: ProfileContentWidth(
        child: state.when(
          loading: () => ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
            children: const [GlassLoading(cards: 4, cardHeight: 140)],
          ),
          error: (error, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 130),
            children: [
              GlassErrorState(
                error: error,
                message: context.tr(
                  'Could not load your dashboard. Check your connection.',
                  'ဒက်ရှ်ဘုတ်ကို မရယူနိုင်ပါ။ အင်တာနက်စစ်ပါ။',
                ),
                onRetry: () => ref.invalidate(dashboardControllerProvider),
              ),
            ],
          ),
          data: (data) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(dashboardControllerProvider);
              await ref.read(dashboardControllerProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
              children: [
                _StatusPanel(data: data),
                const SizedBox(height: 12),
                _ActivityRow(data: data),
                const SizedBox(height: 12),
                _PerformancePanel(data: data),
                if (data.chartsEnabled) ...[
                  const SizedBox(height: 12),
                  _ChartsPanel(data: data),
                ],
                const SizedBox(height: 12),
                _ListingsPanel(data: data),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.data});
  final DashboardSummary data;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final statuses = <({String key, String label, String? tab})>[
      (key: 'active', label: context.tr('Active', 'လက်ရှိ'), tab: 'public'),
      (key: 'expired', label: context.tr('Expired', 'သက်တမ်းကုန်'), tab: null),
      (key: 'sold', label: context.tr('Sold', 'ရောင်းပြီး'), tab: 'sold'),
      (
        key: 'inactive',
        label: context.tr('Hidden', 'ဖျောက်ထား'),
        tab: 'private',
      ),
      (
        key: 'removed',
        label: context.tr('Removed', 'ပယ်ဖျက်'),
        tab: 'rejected',
      ),
    ];
    return GlassPanel(
      radius: 24,
      blur: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('My listings', 'ကျွန်ုပ်၏ ကြော်ငြာများ'),
            style: TextStyle(
              color: palette.ink,
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final status in statuses)
                SizedBox(
                  width: 100,
                  child: StatTile(
                    label: status.label,
                    value: formatCount(data.listingsByStatus[status.key] ?? 0),
                    onTap: status.tab == null
                        ? null
                        : () => context.go('/profile?tab=${status.tab}'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends ConsumerWidget {
  const _ActivityRow({required this.data});
  final DashboardSummary data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billing = ref.watch(billingEnabledProvider);
    final chatEnabled = ref.watch(chatEnabledProvider);
    final chat = SummaryStatCard(
      label: context.tr('Chats', 'စကားပြောခန်းများ'),
      value: formatCount(data.chatConversations),
      footnote: data.chatUnreadMessages > 0
          ? context
                .tr(':count unread', ':count မဖတ်ရသေး')
                .replaceAll(':count', '${data.chatUnreadMessages}')
          : null,
      onTap: chatEnabled ? () => context.push('/messages') : null,
    );
    final orders = SummaryStatCard(
      label: context.tr('Pending orders', 'စောင့်ဆိုင်းနေသော အော်ဒါများ'),
      value: formatCount(data.pendingOrdersTotal),
      footnote: data.pendingUnderReview > 0
          ? context
                .tr(':count under review', ':count စစ်ဆေးနေသည်')
                .replaceAll(':count', '${data.pendingUnderReview}')
          : null,
      onTap: () => context.push('/profile/orders'),
    );
    if (!billing) return chat;
    return Row(
      children: [
        Expanded(child: chat),
        const SizedBox(width: 10),
        Expanded(child: orders),
      ],
    );
  }
}

class _PerformancePanel extends StatelessWidget {
  const _PerformancePanel({required this.data});
  final DashboardSummary data;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return GlassPanel(
      radius: 24,
      blur: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('Performance', 'စွမ်းဆောင်ရည်'),
            style: TextStyle(
              color: palette.ink,
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            context.tr(
              'Inquiries are calls plus new chats.',
              'စုံစမ်းမှုများ = ဖုန်းခေါ်ဆိုမှု + စကားပြောအသစ်များ',
            ),
            style: TextStyle(color: palette.muted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          _PeriodCard(
            label: context.tr('Last 7 days', 'နောက်ဆုံး ၇ ရက်'),
            period: data.stats.last7Days,
            showChange: true,
          ),
          const SizedBox(height: 8),
          _PeriodCard(
            label: context.tr('Last 30 days', 'နောက်ဆုံး ၃၀ ရက်'),
            period: data.stats.last30Days,
            showChange: true,
          ),
          const SizedBox(height: 8),
          _PeriodCard(
            label: context.tr('All time', 'အစမှအဆုံး'),
            period: data.stats.allTime,
            showChange: false,
          ),
        ],
      ),
    );
  }
}

class _PeriodCard extends StatelessWidget {
  const _PeriodCard({
    required this.label,
    required this.period,
    required this.showChange,
  });
  final String label;
  final DashboardStatsPeriod period;
  final bool showChange;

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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: TextStyle(
              color: palette.ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          _MetricLine(
            label: context.tr('Views', 'ကြည့်ရှုမှု'),
            value: formatCount(period.views),
            change: showChange ? period.viewsChangePercent : null,
            showDash: showChange && period.viewsChangePercent == null,
          ),
          const SizedBox(height: 6),
          _MetricLine(
            label: context.tr('Inquiries', 'စုံစမ်းမှု'),
            value: formatCount(period.inquiries),
            change: showChange ? period.inquiriesChangePercent : null,
            showDash: showChange && period.inquiriesChangePercent == null,
          ),
        ],
      ),
    );
  }
}

class _MetricLine extends StatelessWidget {
  const _MetricLine({
    required this.label,
    required this.value,
    this.change,
    this.showDash = false,
  });
  final String label;
  final String value;
  final double? change;
  final bool showDash;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    Color color;
    if (change == null) {
      color = palette.muted;
    } else if (change! > 0) {
      color = palette.success;
    } else if (change! < 0) {
      color = palette.destructive;
    } else {
      color = palette.muted;
    }
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: palette.muted, fontSize: 12.5),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: palette.ink,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (showDash) ...[
          const SizedBox(width: 8),
          Text(
            '–',
            style: TextStyle(
              color: palette.muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ] else if (change != null) ...[
          const SizedBox(width: 8),
          Text(
            formatPercent(change),
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ],
    );
  }
}

class _ChartsPanel extends StatelessWidget {
  const _ChartsPanel({required this.data});
  final DashboardSummary data;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final labels = [for (final point in data.chart) point.date];
    final views = [for (final point in data.chart) point.views];
    final inquiries = [for (final point in data.chart) point.inquiries];
    final viewsTotal = views.fold<int>(0, (sum, value) => sum + value);
    final viewsPeak = views.isEmpty ? 0 : views.reduce((a, b) => a > b ? a : b);
    final inquiriesTotal = inquiries.fold<int>(0, (sum, value) => sum + value);
    final inquiriesPeak = inquiries.isEmpty
        ? 0
        : inquiries.reduce((a, b) => a > b ? a : b);
    return GlassPanel(
      radius: 24,
      blur: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('Views per day', 'နေ့စဉ် ကြည့်ရှုမှု'),
            style: TextStyle(
              color: palette.ink,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          DashboardBarChart(
            values: views,
            labels: labels,
            color: palette.brand,
            title: context.tr('Views per day', 'နေ့စဉ် ကြည့်ရှုမှု'),
            semanticsSummary: context
                .tr(
                  'Total :total views, peak :peak per day',
                  'စုစုပေါင်း ကြည့်ရှုမှု :total၊ အများဆုံး တစ်ရက်လျှင် :peak',
                )
                .replaceAll(':total', '$viewsTotal')
                .replaceAll(':peak', '$viewsPeak'),
          ),
          const SizedBox(height: 14),
          Text(
            context.tr('Inquiries per day', 'နေ့စဉ် စုံစမ်းမှု'),
            style: TextStyle(
              color: palette.ink,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          DashboardBarChart(
            values: inquiries,
            labels: labels,
            color: palette.isDark
                ? const Color(0xffb6a2ff)
                : const Color(0xff684deb),
            title: context.tr('Inquiries per day', 'နေ့စဉ် စုံစမ်းမှု'),
            semanticsSummary: context
                .tr(
                  'Total :total inquiries, peak :peak per day',
                  'စုစုပေါင်း စုံစမ်းမှု :total၊ အများဆုံး တစ်ရက်လျှင် :peak',
                )
                .replaceAll(':total', '$inquiriesTotal')
                .replaceAll(':peak', '$inquiriesPeak'),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr(
              'Stats update hourly.',
              'စာရင်းအင်းများ တစ်နာရီတစ်ကြိမ် မွမ်းမံပါသည်။',
            ),
            style: TextStyle(color: palette.muted, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

class _ListingsPanel extends StatelessWidget {
  const _ListingsPanel({required this.data});
  final DashboardSummary data;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return GlassPanel(
      radius: 24,
      blur: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('Listing stats', 'ကြော်ငြာ စာရင်းအင်း'),
            style: TextStyle(
              color: palette.ink,
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (data.listings.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                context.tr(
                  'No active listings yet.',
                  'လက်ရှိကြော်ငြာ မရှိသေးပါ။',
                ),
                style: TextStyle(color: palette.muted, fontSize: 13),
              ),
            )
          else
            for (var i = 0; i < data.listings.length; i++) ...[
              if (i > 0) Divider(color: palette.line, height: 20),
              _ListingStatsRow(listing: data.listings[i]),
            ],
        ],
      ),
    );
  }
}

class _ListingStatsRow extends StatelessWidget {
  const _ListingStatsRow({required this.listing});
  final DashboardListingRow listing;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      button: true,
      label: listing.title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap(
          () => context.push('/profile/dashboard/listings/${listing.id}'),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    listing.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (listing.isFeatured)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: GlassChip(
                      label: listing.featuredUntil != null
                          ? context
                                .tr(
                                  'Featured until :date',
                                  ':date အထိ ထိပ်တင်ထားသည်',
                                )
                                .replaceAll(
                                  ':date',
                                  formatYangon(
                                    listing.featuredUntil,
                                    pattern: 'd MMM',
                                  ),
                                )
                          : context.tr('Featured', 'ထိပ်တင်'),
                      variant: GlassChipVariant.warning,
                    ),
                  ),
                const SizedBox(width: 4),
                Icon(LucideIcons.chevronRight, size: 18, color: palette.muted),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${formatCount(listing.viewsCount)} ${context.tr('views', 'ကြည့်')} · '
              '${formatCount(listing.inquiriesCount)} ${context.tr('inquiries', 'စုံစမ်း')} · '
              '${formatCount(listing.favoritesCount)} ${context.tr('favorites', 'အကြိုက်')}',
              style: TextStyle(color: palette.muted, fontSize: 12),
            ),
            const SizedBox(height: 2),
            Text(
              context
                  .tr(
                    '30 days: :views views · :inquiries inquiries',
                    '၃၀ ရက်- ကြည့် :views · စုံစမ်း :inquiries',
                  )
                  .replaceAll(':views', '${listing.viewsLast30Days}')
                  .replaceAll(':inquiries', '${listing.inquiriesLast30Days}'),
              style: TextStyle(color: palette.muted, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}
