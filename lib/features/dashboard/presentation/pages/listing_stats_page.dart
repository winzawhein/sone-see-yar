import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_chip.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../profile/presentation/widgets/profile_shell.dart';
import '../../application/controllers/dashboard_controller.dart';
import '../widgets/bar_chart.dart';

class ListingStatsPage extends ConsumerWidget {
  const ListingStatsPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final state = ref.watch(listingStatsProvider(id));
    return ProfileSubPageScaffold(
      title: context.tr('Listing stats', 'ကြော်ငြာ စာရင်းအင်း'),
      child: ProfileContentWidth(
        child: state.when(
          loading: () => ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
            children: const [GlassLoading(cards: 2, cardHeight: 160)],
          ),
          error: (error, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 130),
            children: [
              GlassErrorState(
                error: error,
                message: context.tr(
                  'Could not load listing stats.',
                  'ကြော်ငြာ စာရင်းအင်းကို မရယူနိုင်ပါ။',
                ),
                onRetry: () => ref.invalidate(listingStatsProvider(id)),
              ),
            ],
          ),
          data: (stats) {
            final row = stats.row;
            final labels = [for (final point in stats.chart) point.date];
            final views = [for (final point in stats.chart) point.views];
            final inquiries = [
              for (final point in stats.chart) point.inquiries,
            ];
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(listingStatsProvider(id));
                await ref.read(listingStatsProvider(id).future);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
                children: [
                  GlassPanel(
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
                                row.title,
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (row.isFeatured)
                              GlassChip(
                                label: row.featuredUntil != null
                                    ? context
                                          .tr(
                                            'Featured until :date',
                                            ':date အထိ ထိပ်တင်ထားသည်',
                                          )
                                          .replaceAll(
                                            ':date',
                                            formatYangon(
                                              row.featuredUntil,
                                              pattern: 'd MMM yyyy',
                                            ),
                                          )
                                    : context.tr('Featured', 'ထိပ်တင်'),
                                variant: GlassChipVariant.warning,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          row.statusLabel.isNotEmpty
                              ? row.statusLabel
                              : row.status,
                          style: TextStyle(color: palette.muted, fontSize: 12.5),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _Metric(
                              label: context.tr('Views', 'ကြည့်ရှုမှု'),
                              value: formatCount(row.viewsCount),
                            ),
                            _Metric(
                              label: context.tr('Inquiries', 'စုံစမ်းမှု'),
                              value: formatCount(row.inquiriesCount),
                            ),
                            _Metric(
                              label: context.tr('Favorites', 'အကြိုက်'),
                              value: formatCount(row.favoritesCount),
                            ),
                            _Metric(
                              label: context.tr('30 day views', '၃၀ ရက် ကြည့်'),
                              value: formatCount(row.viewsLast30Days),
                            ),
                            _Metric(
                              label: context.tr(
                                '30 day inquiries',
                                '၃၀ ရက် စုံစမ်း',
                              ),
                              value: formatCount(row.inquiriesLast30Days),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GlassPanel(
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
                          semanticsSummary: context.tr(
                            '30-day views chart',
                            '၃၀ ရက် ကြည့်ရှုမှု ဇယား',
                          ),
                        ),
                        const SizedBox(height: 12),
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
                          semanticsSummary: context.tr(
                            '30-day inquiries chart',
                            '၃၀ ရက် စုံစမ်းမှု ဇယား',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      width: 112,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: palette.isDark
            ? const Color(0x14ffffff)
            : const Color(0x99ffffff),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: palette.ink,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: palette.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
