import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/taps.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/frost.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../../shared/widgets/glass/glass_toast.dart';
import '../../../auth/application/controllers/current_user_controller.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../favorites/application/controllers/favorites_controller.dart';
import '../../application/controllers/profile_controller.dart';
import '../../../favorites/presentation/widgets/favorite_card.dart';
import '../../../my_listings/application/controllers/my_listings_controller.dart';
import '../../../my_listings/application/providers/my_listings_providers.dart';
import '../../../my_listings/domain/entities/my_listing.dart';
import '../../../my_listings/presentation/widgets/feature_listing_sheet.dart';
import '../../../my_listings/presentation/widgets/mark_sold_sheet.dart';
import '../../../my_listings/presentation/widgets/my_listing_card.dart';
import '../../../my_listings/presentation/widgets/purchased_listing_card.dart';

class ProfileListingsSection extends ConsumerWidget {
  const ProfileListingsSection({super.key, required this.tab});

  final MyListingTab tab;

  static const _tabs = MyListingTab.values;

  String _label(BuildContext context, MyListingTab value) => switch (value) {
    MyListingTab.public => context.tr(
      'Public (Active)',
      'အများမြင်နိုင်သည် (Active)',
    ),
    MyListingTab.favorites => context.tr('Favorites', 'အကြိုက်ဆုံးများ'),
    MyListingTab.purchased => context.tr('Purchased', 'ဝယ်ထားသည်'),
    MyListingTab.private => context.tr(
      'Private (Hidden)',
      'ကိုယ်ပိုင် (ဖျောက်ထား)',
    ),
    MyListingTab.sold => context.tr('Sold', 'ရောင်းပြီး'),
    MyListingTab.rejected => context.tr(
      'Rejected (Removed)',
      'ပယ်ဖျက်ခံရသည် (Removed)',
    ),
  };

  int? _count(ProfileTabCounts? counts, MyListingTab value) {
    if (counts == null) return null;
    return switch (value) {
      MyListingTab.public => counts.publicCount,
      MyListingTab.favorites => counts.favoritesCount,
      MyListingTab.purchased => counts.purchasedCount,
      MyListingTab.private => counts.privateCount,
      MyListingTab.sold => counts.soldCount,
      MyListingTab.rejected => counts.rejectCount,
    };
  }

  void _selectTab(BuildContext context, WidgetRef ref, MyListingTab value) {
    ref.read(myListingTabProvider.notifier).select(value);
    final location = Uri(
      path: '/profile',
      queryParameters: value == MyListingTab.public
          ? null
          : {'tab': value.name},
    ).toString();
    context.replace(location);
  }

  Future<void> _confirmHide(
    BuildContext context,
    WidgetRef ref,
    MyListing listing,
  ) async {
    final confirmed = await showGlassDialog(
      context: context,
      title: context.tr('Hide this listing?', 'ဤကြော်ငြာကို ဖျောက်မည်လား။'),
      message: context.tr(
        'This listing will disappear from public view. You can show it again from your profile.',
        'ဤကြော်ငြာကို အများမမြင်နိုင်တော့ပါ။ ပရိုဖိုင်မှ ပြန်ပြသနိုင်ပါသည်။',
      ),
      confirmLabel: context.tr('Hide', 'ဖျောက်ရန်'),
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(listingActionControllerProvider.notifier).hide(listing.id);
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    MyListing listing,
  ) async {
    final confirmed = await showGlassDialog(
      context: context,
      title: context.tr('Delete this listing?', 'ဤကြော်ငြာကို ဖျက်မည်လား။'),
      message: context.tr('This cannot be undone.', 'ပြန်လည်ရယူ၍ မရနိုင်ပါ။'),
      confirmLabel: context.tr('Delete', 'ဖျက်ရန်'),
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref
        .read(listingActionControllerProvider.notifier)
        .deleteListing(listing.id);
  }

  Future<void> _openEdit(
    BuildContext context,
    WidgetRef ref,
    MyListing listing,
  ) async {
    await context.push('/profile/listings/${listing.id}/edit');
    ref.invalidate(myListingsProvider);
    ref.invalidate(myListingsCountsProvider);
    ref.invalidate(profileOverviewProvider);
  }

  Future<void> _openFeature(
    BuildContext context,
    WidgetRef ref,
    MyListing listing,
  ) async {
    final ok = await showFeatureListingSheet(context, listing: listing);
    if (ok == true) {
      ref.invalidate(myListingsProvider);
      ref.invalidate(myListingsCountsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final counts = ref.watch(
      currentUserProvider.select((user) => user.value?.tabCounts),
    );
    final action = ref.watch(listingActionControllerProvider);
    final activeCount = _count(counts, tab);

    ref.listen<ListingActionState>(listingActionControllerProvider, (
      previous,
      next,
    ) {
      final failure = next.failure;
      if (failure != null && failure != previous?.failure) {
        showGlassToast(
          context,
          failure.message ??
              context.tr(
                'Could not update this listing. Try again.',
                'ကြော်ငြာကို မွမ်းမံ၍ မရပါ။ ထပ်စမ်းပါ။',
              ),
          tone: GlassBannerTone.error,
        );
        return;
      }
      final message = next.message;
      if (message != null && message != previous?.message) {
        showGlassToast(context, message, tone: GlassBannerTone.success);
      }
    });

    return GlassPanel(
      radius: 24,
      blur: 22,
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.layers, size: 20, color: palette.brand),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr('My listings', 'ကျွန်ုပ်၏ ကြော်ငြာများ'),
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              if (activeCount != null)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(
                    '$activeCount',
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 8) / 2;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in _tabs)
                    SizedBox(
                      width: tileWidth,
                      child: _TabPill(
                        key: ValueKey(
                          'profile-tab-${value == MyListingTab.rejected ? 'reject' : value.name}',
                        ),
                        label: _label(context, value),
                        count: _count(counts, value),
                        selected: value == tab,
                        onTap: () => _selectTab(context, ref, value),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          if (tab == MyListingTab.favorites)
            const _FavoritesTabBody()
          else if (tab == MyListingTab.purchased)
            const _PurchasedTabBody()
          else
            _ListingsTabBody(
              tab: tab,
              onEdit: (listing) => _openEdit(context, ref, listing),
              onRetryPublish: (listing) => ref
                  .read(listingActionControllerProvider.notifier)
                  .retryPublish(listing.id),
              onMarkSold: (listing) => showMarkSoldSheet(context, listing),
              onHide: (listing) => _confirmHide(context, ref, listing),
              onShowAgain: (listing) => ref
                  .read(listingActionControllerProvider.notifier)
                  .showAgain(listing.id),
              onFeature: (listing) => _openFeature(context, ref, listing),
              onDelete: (listing) => _confirmDelete(context, ref, listing),
              onTap: (listing) => context.push('/listings/${listing.id}'),
              pendingAction: (id) => action.pending[id],
            ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final content = Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: selected
            ? LinearGradient(
                colors: [
                  palette.brand.withValues(alpha: palette.isDark ? 0.30 : 0.16),
                  palette.activePill,
                ],
              )
            : null,
        color: selected ? null : palette.soft,
        border: Border.all(
          color: selected ? palette.brand.withValues(alpha: 0.4) : palette.line,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? palette.brand : palette.ink,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
            padding: const EdgeInsets.symmetric(horizontal: 5),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? palette.brand.withValues(
                      alpha: palette.isDark ? 0.35 : 0.16,
                    )
                  : palette.line.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              count?.toString() ?? '–',
              style: TextStyle(
                color: selected ? palette.brand : palette.muted,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: count == null ? label : '$label, $count',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap(onTap),
        child: selected
            ? Frost(
                radius: 14,
                blur: 18,
                rim: palette.brand.withValues(alpha: 0.45).toARGB32(),
                colors: palette.ice,
                shadow: false,
                child: content,
              )
            : content,
      ),
    );
  }
}

class _ListingsTabBody extends ConsumerWidget {
  const _ListingsTabBody({
    required this.tab,
    required this.onEdit,
    required this.onRetryPublish,
    required this.onMarkSold,
    required this.onHide,
    required this.onShowAgain,
    required this.onFeature,
    required this.onDelete,
    required this.onTap,
    required this.pendingAction,
  });

  final MyListingTab tab;
  final void Function(MyListing) onEdit;
  final void Function(MyListing) onRetryPublish;
  final void Function(MyListing) onMarkSold;
  final void Function(MyListing) onHide;
  final void Function(MyListing) onShowAgain;
  final void Function(MyListing) onFeature;
  final void Function(MyListing) onDelete;
  final void Function(MyListing) onTap;
  final String? Function(String id) pendingAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = myListingsProvider(tab);
    final state = ref.watch(provider);
    return state.when(
      loading: () => const GlassLoading(cards: 3, cardHeight: 132),
      error: (error, _) => GlassErrorState(
        error: error,
        message: context.tr(
          'Could not load your listings. Check your connection.',
          'သင့်ကြော်ငြာများကို မရယူနိုင်ပါ။ အင်တာနက်စစ်ပါ။',
        ),
        onRetry: () => ref.invalidate(provider),
      ),
      data: (page) {
        if (page.items.isEmpty) {
          return GlassEmptyState(
            icon: tab == MyListingTab.rejected
                ? LucideIcons.shieldAlert
                : LucideIcons.packageOpen,
            title: context.tr(
              'You have no listings here yet.',
              'ဒီနေရာမှာ ကြော်ငြာ မရှိသေးပါ။',
            ),
            body: tab == MyListingTab.public
                ? context.tr(
                    'Post your first listing to start selling.',
                    'ရောင်းချရန် ပထမဆုံးကြော်ငြာကို တင်ပါ။',
                  )
                : tab == MyListingTab.rejected
                ? context.tr(
                    'Removed listings stay here so you can review them.',
                    'ပယ်ဖျက်ခံရသော ကြော်ငြာများကို ဤနေရာတွင် ကြည့်ရှုနိုင်ပါသည်။',
                  )
                : null,
            ctaLabel: tab == MyListingTab.public
                ? context.tr('Post a listing', 'ကြော်ငြာတင်ရန်')
                : null,
            onCta: tab == MyListingTab.public
                ? () => context.push('/sell')
                : null,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < page.items.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              MyListingCard(
                listing: page.items[i],
                pendingAction: pendingAction(page.items[i].id),
                onTap: () => onTap(page.items[i]),
                onEdit: () => onEdit(page.items[i]),
                onRetryPublish: () => onRetryPublish(page.items[i]),
                onMarkSold: () => onMarkSold(page.items[i]),
                onHide: () => onHide(page.items[i]),
                onShowAgain: () => onShowAgain(page.items[i]),
                onFeature: () => onFeature(page.items[i]),
                onDelete: () => onDelete(page.items[i]),
              ),
            ],
            if (page.loadMoreError != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: GlassBanner(
                  tone: GlassBannerTone.error,
                  message: context.tr(
                    'Could not load more listings.',
                    'နောက်ထပ်ကြော်ငြာများကို မရယူနိုင်ပါ။',
                  ),
                ),
              ),
            if (page.loadingMore)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Center(
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppPalette.of(context).brand,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PurchasedTabBody extends ConsumerWidget {
  const _PurchasedTabBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = myListingsProvider(MyListingTab.purchased);
    final state = ref.watch(provider);
    return state.when(
      loading: () => const GlassLoading(cards: 2, cardHeight: 200),
      error: (error, _) => GlassErrorState(
        error: error,
        message: context.tr(
          'Could not load your purchases.',
          'ဝယ်ထားသော ပစ္စည်းများကို မရယူနိုင်ပါ။',
        ),
        onRetry: () => ref.invalidate(provider),
      ),
      data: (page) {
        if (page.purchased.isEmpty) {
          return GlassEmptyState(
            icon: LucideIcons.shoppingBag,
            title: context.tr(
              'No confirmed purchases yet.',
              'အတည်ပြုပြီး ဝယ်ယူမှု မရှိသေးပါ။',
            ),
            body: context.tr(
              'Your confirmed purchases will appear here.',
              'အတည်ပြုပြီးသော ဝယ်ယူမှုများကို ဤနေရာတွင် ကြည့်နိုင်ပါမည်။',
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PurchasedListingsGrid(items: page.purchased),
            if (page.loadMoreError != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: GlassBanner(
                  tone: GlassBannerTone.error,
                  message: context.tr(
                    'Could not load more purchases.',
                    'နောက်ထပ် ဝယ်ယူမှုများကို မရယူနိုင်ပါ။',
                  ),
                ),
              ),
            if (page.loadingMore)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Center(
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppPalette.of(context).brand,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FavoritesTabBody extends ConsumerWidget {
  const _FavoritesTabBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(favoritesControllerProvider);
    return state.when(
      loading: () => const GlassLoading(cards: 2, cardHeight: 200),
      error: (error, _) => GlassErrorState(
        error: error,
        message: context.tr(
          'Could not load favorites.',
          'အကြိုက်ဆုံးများကို မရယူနိုင်ပါ။',
        ),
        onRetry: () => ref.invalidate(favoritesControllerProvider),
      ),
      data: (page) {
        if (page.items.isEmpty) {
          return GlassEmptyState(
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
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            if (page.loadingMore)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Center(
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppPalette.of(context).brand,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
