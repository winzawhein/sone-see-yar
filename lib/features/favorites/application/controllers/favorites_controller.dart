import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../../../../shared/models/paged_state.dart';
import '../../../my_listings/application/providers/my_listings_providers.dart';
import '../../../my_listings/domain/entities/my_listing.dart';
import '../../../profile/application/controllers/profile_controller.dart';
import '../../domain/repositories/favorites_repository.dart';
import '../providers/favorites_providers.dart';

/// Legacy summary provider kept for older pages/invalidation targets.
final favoritesOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(favoritesRepositoryProvider).mine();
  return result.summaries(
    ['title', 'listing.title'],
    ['price_display', 'listing.price_display'],
  );
}, retry: (_, _) => null);

final favoritesControllerProvider =
    AsyncNotifierProvider.autoDispose<FavoritesController, PagedState<FavoriteItem>>(
      FavoritesController.new,
      retry: (_, _) => null,
    );

class FavoritesController extends AsyncNotifier<PagedState<FavoriteItem>> {
  int _generation = 0;
  bool _loadingMore = false;

  @override
  Future<PagedState<FavoriteItem>> build() async {
    final payload = await ref.read(favoritesRepositoryProvider).fetchFavorites();
    return PagedState(items: payload.items, meta: payload.meta);
  }

  Future<void> refresh() async {
    final generation = ++_generation;
    _loadingMore = false;
    final previous = state.value;
    try {
      final result = await ref
          .read(favoritesRepositoryProvider)
          .fetchFavorites();
      if (!ref.mounted || generation != _generation) return;
      state = AsyncData(PagedState(items: result.items, meta: result.meta));
    } catch (error, stackTrace) {
      if (!ref.mounted || generation != _generation) return;
      state = previous != null
          ? AsyncData(previous)
          : AsyncError(error, stackTrace);
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || _loadingMore || !current.hasMore) return;
    _loadingMore = true;
    final generation = _generation;
    state = AsyncData(
      current.copyWith(loadingMore: true, clearLoadMoreError: true),
    );
    try {
      final next = current.meta!.currentPage + 1;
      final result = await ref
          .read(favoritesRepositoryProvider)
          .fetchFavorites(page: next);
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      final ids = latest.items.map((e) => e.listing.id).toSet();
      state = AsyncData(
        latest.copyWith(
          items: [
            ...latest.items,
            ...result.items.where((item) => ids.add(item.listing.id)),
          ],
          meta: result.meta,
          loadingMore: false,
        ),
      );
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      state = AsyncData(latest.copyWith(loadingMore: false, loadMoreError: error));
    } finally {
      _loadingMore = false;
    }
  }

  /// Optimistically removes a favorite and restores the card on failure.
  Future<bool> removeFavorite(String listingId) async {
    final current = state.value;
    if (current == null) return false;
    final index = current.items.indexWhere((e) => e.listing.id == listingId);
    if (index < 0) return false;
    final removed = current.items[index];
    final optimistic = current.copyWith(
      items: [...current.items]..removeAt(index),
    );
    state = AsyncData(optimistic);
    try {
      await ref
          .read(favoritesRepositoryProvider)
          .removeFavorite(listingId);
      if (!ref.mounted) return true;
      ref.invalidate(myListingsCountsProvider);
      ref.invalidate(profileOverviewProvider);
      return true;
    } catch (error) {
      if (!ref.mounted) return false;
      final latest = state.value ?? optimistic;
      final restored = [...latest.items];
      if (!restored.any((e) => e.listing.id == listingId)) {
        restored.insert(index.clamp(0, restored.length), removed);
      }
      state = AsyncData(
        latest.copyWith(items: restored, loadMoreError: null),
      );
      return false;
    }
  }
}
