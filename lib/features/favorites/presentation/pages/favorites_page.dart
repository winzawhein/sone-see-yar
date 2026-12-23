import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../profile/presentation/widgets/profile_shell.dart';
import '../../application/controllers/favorites_controller.dart';
import '../widgets/favorite_card.dart';

class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key, required this.title, this.tab});
  final String title;
  final int? tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final state = ref.watch(favoritesControllerProvider);
    return ProfileSubPageScaffold(
      title: context.tr('Favorites', 'အကြိုက်ဆုံးများ'),
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/profile');
        }
      },
      child: ProfileContentWidth(
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.metrics.pixels >=
                notification.metrics.maxScrollExtent - 320) {
              ref.read(favoritesControllerProvider.notifier).loadMore();
            }
            return false;
          },
          child: RefreshIndicator(
            onRefresh: () =>
                ref.read(favoritesControllerProvider.notifier).refresh(),
            child: state.when(
              loading: () => ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 126),
                children: const [GlassLoading(cards: 4, cardHeight: 190)],
              ),
              error: (error, _) => ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 126),
                children: [
                  GlassErrorState(
                    error: error,
                    message: context.tr(
                      'Could not load favorites. Check your connection.',
                      'အကြိုက်ဆုံးများကို မရယူနိုင်ပါ။ အင်တာနက်စစ်ပါ။',
                    ),
                    onRetry: () =>
                        ref.invalidate(favoritesControllerProvider),
                  ),
                ],
              ),
              data: (page) {
                if (page.items.isEmpty) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 126),
                    children: [
                      GlassEmptyState(
                        icon: LucideIcons.heart,
                        title: context.tr(
                          'You have no saved listings yet.',
                          'သိမ်းထားသော ကြော်ငြာ မရှိသေးပါ။',
                        ),
                        body: context.tr(
                          'Tap the heart on a listing to save it.',
                          'သိမ်းရန် ကြော်ငြာပေါ်ရှိ နှလုံးပုံကို နှိပ်ပါ။',
                        ),
                        ctaLabel: context.tr('Browse listings', 'ကြော်ငြာများ ကြည့်ရန်'),
                        onCta: () => context.go('/home'),
                      ),
                    ],
                  );
                }
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 126),
                  children: [
                    Row(
                      children: [
                        Text(
                          context.tr(
                            '${page.items.length} saved',
                            '${page.items.length} ခု သိမ်းထားသည်', '已收藏 ${page.items.length} 件',
                          ),
                          style: TextStyle(
                            color: palette.muted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FavoritesGrid(
                      items: page.items,
                      shrinkWrap: true,
                      onRemove: (item) async {
                        final ok = await ref
                            .read(favoritesControllerProvider.notifier)
                            .removeFavorite(item.listing.id);
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                context.tr(
                                  'Could not remove favorite. Try again.',
                                  'ဖယ်ရှား၍ မရပါ။ ထပ်စမ်းပါ။',
                                ),
                              ),
                            ),
                          );
                        }
                      },
                    ),
                    if (page.loadMoreError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: GlassBanner(
                          tone: GlassBannerTone.error,
                          message: context.tr(
                            'Could not load more. Pull to refresh.',
                            'နောက်ထပ် မရယူနိုင်ပါ။ ပြန်ဆွဲပါ။',
                          ),
                        ),
                      ),
                    if (page.loadingMore)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: palette.brand,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
