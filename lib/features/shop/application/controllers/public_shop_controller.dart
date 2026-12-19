import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/paged_state.dart';
import '../../../marketplace/domain/entities/catalog.dart';
import '../../domain/entities/shop.dart';
import '../../domain/repositories/shop_repository.dart';
import '../providers/shop_providers.dart';

final publicShopProvider = FutureProvider.autoDispose.family<Shop, String>((
  ref,
  slug,
) async {
  return ref.watch(shopRepositoryProvider).fetchPublicShop(slug);
}, retry: (_, _) => null);

final publicShopListingsProvider = AsyncNotifierProvider.autoDispose
    .family<PublicShopListingsController, PagedState<Listing>, String>(
      PublicShopListingsController.new,
      retry: (_, _) => null,
    );

class PublicShopListingsController extends AsyncNotifier<PagedState<Listing>> {
  PublicShopListingsController(this.slug);

  final String slug;
  int _generation = 0;
  bool _loadingMore = false;

  @override
  Future<PagedState<Listing>> build() async {
    final result = await ref
        .read(shopRepositoryProvider)
        .fetchPublicListings(slug);
    return PagedState(items: result.items, meta: result.meta);
  }

  Future<void> refresh() async {
    final generation = ++_generation;
    _loadingMore = false;
    final previous = state.value;
    try {
      final result = await ref
          .read(shopRepositoryProvider)
          .fetchPublicListings(slug);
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
      final nextPage = current.meta!.currentPage + 1;
      final result = await ref
          .read(shopRepositoryProvider)
          .fetchPublicListings(slug, page: nextPage);
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      final ids = latest.items.map((item) => item.id).toSet();
      state = AsyncData(
        latest.copyWith(
          items: [
            ...latest.items,
            ...result.items.where((item) => ids.add(item.id)),
          ],
          meta: result.meta,
          loadingMore: false,
        ),
      );
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(loadingMore: false, loadMoreError: error),
      );
    } finally {
      _loadingMore = false;
    }
  }
}
