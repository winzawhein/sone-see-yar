import 'dart:async';

import '../../../marketplace/application/controllers/storefront.dart';
import '../../../marketplace/application/providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';
import 'package:sone_see_yar/core/services/session.dart';

import '../../../../shared/models/paged_state.dart';
import '../../../chat/application/providers/chat_providers.dart';
import '../../../favorites/application/controllers/favorites_controller.dart';
import '../../../favorites/application/providers/favorites_providers.dart';
import '../../../favorites/domain/repositories/favorites_repository.dart';
import '../../../profile/application/controllers/profile_controller.dart';
import '../../../sales/application/providers/sales_providers.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../domain/entities/my_listing.dart';
import '../../domain/repositories/my_listings_repository.dart';
import '../providers/my_listings_providers.dart';

/// Legacy summary provider kept for older pages/invalidation targets.
final myListingsOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(myListingsRepositoryProvider).mine();
  return result.summaries(['title'], ['status_label', 'price_display']);
}, retry: (_, _) => null);

enum MyListingTab { public, favorites, purchased, private, sold, rejected }

MyListingTab parseMyListingTab(String? value) => switch (value) {
  'favorites' => MyListingTab.favorites,
  'purchased' => MyListingTab.purchased,
  'private' => MyListingTab.private,
  'sold' => MyListingTab.sold,
  'rejected' => MyListingTab.rejected,
  _ => MyListingTab.public,
};

final myListingTabProvider =
    NotifierProvider.autoDispose<MyListingTabController, MyListingTab>(
      MyListingTabController.new,
    );

class MyListingTabController extends Notifier<MyListingTab> {
  @override
  MyListingTab build() => MyListingTab.public;

  void select(MyListingTab tab) {
    if (state != tab) state = tab;
  }

  void syncFromQuery(String? value) {
    final parsed = parseMyListingTab(value);
    if (state != parsed) state = parsed;
  }
}

class MyListingsState {
  const MyListingsState({
    this.items = const [],
    this.meta,
    this.loadingMore = false,
    this.loadMoreError,
    this.favorites = const [],
    this.favoritesMeta,
    this.purchased = const [],
    this.purchasedMeta,
  });

  final List<MyListing> items;
  final PaginationMeta? meta;
  final bool loadingMore;
  final Object? loadMoreError;
  final List<FavoriteItem> favorites;
  final PaginationMeta? favoritesMeta;
  final List<PurchasedListing> purchased;
  final PaginationMeta? purchasedMeta;

  bool get hasMore => meta?.hasMore ?? false;

  MyListingsState copyWith({
    List<MyListing>? items,
    PaginationMeta? meta,
    bool? loadingMore,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
    List<FavoriteItem>? favorites,
    PaginationMeta? favoritesMeta,
    List<PurchasedListing>? purchased,
    PaginationMeta? purchasedMeta,
  }) => MyListingsState(
    items: items ?? this.items,
    meta: meta ?? this.meta,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreError: clearLoadMoreError
        ? null
        : (loadMoreError ?? this.loadMoreError),
    favorites: favorites ?? this.favorites,
    favoritesMeta: favoritesMeta ?? this.favoritesMeta,
    purchased: purchased ?? this.purchased,
    purchasedMeta: purchasedMeta ?? this.purchasedMeta,
  );
}

final myListingsProvider = AsyncNotifierProvider.autoDispose
    .family<MyListingsController, MyListingsState, MyListingTab>(
      MyListingsController.new,
      retry: (_, _) => null,
    );

class MyListingsController extends AsyncNotifier<MyListingsState> {
  MyListingsController(this.tab);
  final MyListingTab tab;

  Timer? _timer;
  bool _polling = false;
  int _generation = 0;

  @override
  Future<MyListingsState> build() async {
    ref.onDispose(() {
      _generation++;
      _timer?.cancel();
      _timer = null;
    });
    final token = ref.watch(sessionTokenProvider);
    if (token == null) {
      throw const AppFailure(FailureKind.unauthorized, status: 401);
    }
    if (tab == MyListingTab.favorites) {
      final favorites = await ref.watch(favoritesControllerProvider.future);
      return MyListingsState(
        favorites: favorites.items,
        favoritesMeta: favorites.meta,
      );
    }
    if (tab == MyListingTab.purchased) {
      final purchased = await ref
          .read(myListingsRepositoryProvider)
          .fetchPurchased();
      return MyListingsState(
        purchased: purchased.items,
        purchasedMeta: purchased.meta,
      );
    }
    final result = await _fetchFirstPage();
    _syncPolling(result.items);
    return MyListingsState(items: result.items, meta: result.meta);
  }

  Future<({List<MyListing> items, PaginationMeta meta})>
  _fetchFirstPage() async {
    if (tab == MyListingTab.favorites) {
      final favorites = await ref
          .read(favoritesRepositoryProvider)
          .fetchFavorites();
      // This branch is not used; favorites are delegated to the dedicated
      // controller. Kept to satisfy exhaustiveness.
      return (
        items: <MyListing>[],
        meta: PaginationMeta(
          currentPage: favorites.meta.currentPage,
          perPage: favorites.meta.perPage,
          total: favorites.meta.total,
          lastPage: favorites.meta.lastPage,
        ),
      );
    }
    final repo = ref.read(myListingsRepositoryProvider);
    if (tab == MyListingTab.public) {
      final page = await repo.fetchListings(status: 'active', page: 1);
      var publishing = const <MyListing>[];
      try {
        publishing = (await ref.read(myListingsCountsProvider.future))
            .publishingItems;
      } catch (_) {
        /* Publishing workaround is best-effort; active list still loads. */
      }
      final ids = page.items.map((e) => e.id).toSet();
      return (
        items: [
          ...publishing.where((item) => !ids.contains(item.id)),
          ...page.items,
        ],
        meta: page.meta,
      );
    }
    final status = switch (tab) {
      MyListingTab.private => 'inactive',
      MyListingTab.sold => 'sold',
      MyListingTab.rejected => 'removed',
      _ => 'active',
    };
    final page = await repo.fetchListings(status: status, page: 1);
    return (items: page.items, meta: page.meta);
  }

  /// Drop a confirmed sale even while the active page is being refetched.
  void removeSold(String id) {
    final page = state.value;
    if (tab != MyListingTab.public ||
        page == null ||
        !page.items.any((item) => item.id == id)) {
      return;
    }
    _generation++;
    state = AsyncData(
      page.copyWith(
        items: page.items
            .where((item) => item.id != id)
            .toList(growable: false),
        loadingMore: false,
      ),
    );
  }

  Future<void> refresh() async {
    final generation = ++_generation;
    if (tab == MyListingTab.favorites) {
      await ref.read(favoritesControllerProvider.notifier).refresh();
      if (!ref.mounted || generation != _generation) return;
      final favorites = ref.read(favoritesControllerProvider).value;
      if (favorites != null) {
        state = AsyncData(
          MyListingsState(
            favorites: favorites.items,
            favoritesMeta: favorites.meta,
          ),
        );
      }
      return;
    }
    if (tab == MyListingTab.purchased) {
      final previous = state.value;
      try {
        final result = await ref
            .read(myListingsRepositoryProvider)
            .fetchPurchased();
        if (!ref.mounted || generation != _generation) return;
        state = AsyncData(
          MyListingsState(purchased: result.items, purchasedMeta: result.meta),
        );
      } catch (error, stackTrace) {
        if (!ref.mounted || generation != _generation) return;
        state = previous != null
            ? AsyncData(previous)
            : AsyncError(error, stackTrace);
      }
      return;
    }
    final previous = state.value;
    try {
      final result = await _fetchFirstPage();
      if (!ref.mounted || generation != _generation) return;
      _syncPolling(result.items);
      state = AsyncData(
        MyListingsState(items: result.items, meta: result.meta),
      );
    } catch (error, stackTrace) {
      if (!ref.mounted || generation != _generation) return;
      state = previous != null
          ? AsyncData(previous)
          : AsyncError(error, stackTrace);
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null) return;
    if (tab == MyListingTab.favorites) {
      await ref.read(favoritesControllerProvider.notifier).loadMore();
      if (!ref.mounted) return;
      final favorites = ref.read(favoritesControllerProvider).value;
      if (favorites != null) {
        state = AsyncData(
          current.copyWith(
            favorites: favorites.items,
            favoritesMeta: favorites.meta,
          ),
        );
      }
      return;
    }
    if (tab == MyListingTab.purchased) {
      final meta = current.purchasedMeta;
      if (current.loadingMore || meta == null || !meta.hasMore) return;
      final generation = _generation;
      state = AsyncData(
        current.copyWith(loadingMore: true, clearLoadMoreError: true),
      );
      try {
        final result = await ref
            .read(myListingsRepositoryProvider)
            .fetchPurchased(page: meta.currentPage + 1);
        if (!ref.mounted || generation != _generation) return;
        final latest = state.value ?? current;
        final ids = latest.purchased.map((e) => e.id).toSet();
        state = AsyncData(
          latest.copyWith(
            purchased: [
              ...latest.purchased,
              ...result.items.where((item) => ids.add(item.id)),
            ],
            purchasedMeta: result.meta,
            loadingMore: false,
          ),
        );
      } catch (error) {
        if (!ref.mounted || generation != _generation) return;
        final latest = state.value ?? current;
        state = AsyncData(
          latest.copyWith(loadingMore: false, loadMoreError: error),
        );
      }
      return;
    }
    if (current.loadingMore || !current.hasMore) return;
    final generation = _generation;
    state = AsyncData(
      current.copyWith(loadingMore: true, clearLoadMoreError: true),
    );
    try {
      final nextPage = current.meta!.currentPage + 1;
      final status = switch (tab) {
        MyListingTab.private => 'inactive',
        MyListingTab.sold => 'sold',
        MyListingTab.rejected => 'removed',
        _ => 'active',
      };
      final result = await ref
          .read(myListingsRepositoryProvider)
          .fetchListings(status: status, page: nextPage);
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      final ids = latest.items.map((e) => e.id).toSet();
      final merged = [
        ...latest.items,
        ...result.items.where((item) => ids.add(item.id)),
      ];
      state = AsyncData(
        latest.copyWith(items: merged, meta: result.meta, loadingMore: false),
      );
      _syncPolling(merged);
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(loadingMore: false, loadMoreError: error),
      );
    }
  }

  void _syncPolling(List<MyListing> items) {
    final hasProcessing = items.any((item) => item.isPublishing);
    if (!hasProcessing) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(const Duration(seconds: 3), (_) {
      unawaited(pollOnce());
    });
  }

  /// Exposed for tests and manual refresh triggers.
  Future<void> pollOnce() async {
    if (_polling) return;
    final current = state.value;
    if (current == null) return;
    final processing = current.items
        .where((item) => item.isPublishing)
        .toList();
    if (processing.isEmpty) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _polling = true;
    try {
      final repo = ref.read(myListingsRepositoryProvider);
      final updates = <String, MyListing>{};
      var completed = false;
      for (final item in processing) {
        try {
          final fresh = await repo.fetchListing(item.id);
          updates[item.id] = fresh;
          if (!fresh.isPublishing) completed = true;
        } catch (_) {
          /* Keep polling on transient failures. */
        }
      }
      if (!ref.mounted) return;
      final latest = state.value;
      if (latest == null) return;
      final updatedItems = [
        for (final item in latest.items) updates[item.id] ?? item,
      ];
      state = AsyncData(latest.copyWith(items: updatedItems));
      if (completed) {
        ref.invalidate(myListingsCountsProvider);
        ref.invalidate(profileOverviewProvider);
      }
      _syncPolling(updatedItems);
    } finally {
      _polling = false;
    }
  }
}

class ListingActionState {
  const ListingActionState({
    this.pending = const {},
    this.message,
    this.failure,
    this.buyers = const [],
    this.buyersListingId,
    this.loadingBuyers = false,
  });

  final Map<String, String> pending;
  final String? message;
  final AppFailure? failure;
  final List<SellerBuyerConversation> buyers;
  final String? buyersListingId;
  final bool loadingBuyers;

  bool isPending(String listingId) => pending.containsKey(listingId);

  ListingActionState copyWith({
    Map<String, String>? pending,
    String? message,
    bool clearMessage = false,
    AppFailure? failure,
    bool clearFailure = false,
    List<SellerBuyerConversation>? buyers,
    String? buyersListingId,
    bool? loadingBuyers,
  }) => ListingActionState(
    pending: pending ?? this.pending,
    message: clearMessage ? null : (message ?? this.message),
    failure: clearFailure ? null : (failure ?? this.failure),
    buyers: buyers ?? this.buyers,
    buyersListingId: buyersListingId ?? this.buyersListingId,
    loadingBuyers: loadingBuyers ?? this.loadingBuyers,
  );
}

final listingActionControllerProvider =
    NotifierProvider.autoDispose<ListingActionController, ListingActionState>(
      ListingActionController.new,
    );

class ListingActionController extends Notifier<ListingActionState> {
  @override
  ListingActionState build() => const ListingActionState();

  void clearFeedback() {
    state = state.copyWith(clearMessage: true, clearFailure: true);
  }

  Future<T?> _run<T>(
    String listingId,
    String action,
    Future<T> Function(MyListingsRepository repo) call, {
    String? successFallback,
    String? Function(T result)? messageOf,
  }) async {
    if (state.pending.containsKey(listingId)) return null;
    state = state.copyWith(
      pending: {...state.pending, listingId: action},
      clearMessage: true,
      clearFailure: true,
    );
    try {
      final result = await call(ref.read(myListingsRepositoryProvider));
      if (!ref.mounted) return null;
      _invalidateListingData();
      state = state.copyWith(
        pending: {...state.pending}..remove(listingId),
        message: messageOf?.call(result) ?? successFallback,
      );
      return result;
    } on AppFailure catch (error) {
      if (!ref.mounted) return null;
      final invalidate =
          error.status == 404 ||
          error.code == 'LISTING_NOT_ACTIVE' ||
          error.code == 'LISTING_NOT_EDITABLE' ||
          error.code == 'LISTING_NOT_FOUND';
      if (invalidate) _invalidateListingData();
      state = state.copyWith(
        pending: {...state.pending}..remove(listingId),
        failure: error,
      );
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        pending: {...state.pending}..remove(listingId),
        failure: const AppFailure(FailureKind.server),
      );
      return null;
    }
  }

  void _invalidateListingData() {
    ref.invalidate(myListingsCountsProvider);
    ref.invalidate(myListingsProvider);
    ref.invalidate(profileOverviewProvider);
    ref.invalidate(favoritesControllerProvider);
  }

  Future<bool> hide(String listingId) async {
    final result = await _run<ListingMutation>(
      listingId,
      'hide',
      (repo) => repo.deactivateListing(listingId),
      successFallback: 'Listing hidden.',
      messageOf: (r) => r.message,
    );
    return result != null;
  }

  Future<bool> showAgain(String listingId) async {
    final result = await _run<ListingMutation>(
      listingId,
      'activate',
      (repo) => repo.activateListing(listingId),
      successFallback: 'Listing is public again.',
      messageOf: (r) => r.message,
    );
    return result != null;
  }

  Future<bool> markSold(String listingId) async {
    final result = await _run<ListingMutation>(
      listingId,
      'mark_sold',
      (repo) => repo.markListingSold(listingId),
      successFallback: 'Listing marked as sold.',
      messageOf: (r) => r.message,
    );
    if (result != null && ref.mounted) {
      ref.invalidate(detailsProvider(listingId));
      ref.invalidate(featuredProvider);
      ref.invalidate(listingsProvider);
    }
    return result != null;
  }

  Future<bool> deleteListing(String listingId) async {
    final result = await _run<ListingMutation>(
      listingId,
      'delete',
      (repo) => repo.deleteListing(listingId),
      successFallback: 'Listing deleted.',
      messageOf: (r) => r.message,
    );
    return result != null;
  }

  Future<bool> retryPublish(String listingId) async {
    final result = await _run<ListingMutation>(
      listingId,
      'submit',
      (repo) => repo.submitListing(listingId),
      successFallback: 'Publishing…',
      messageOf: (r) => r.message,
    );
    return result != null;
  }

  Future<bool> requestSaleConfirmation({
    required String listingId,
    required String conversationId,
  }) async {
    if (state.pending.containsKey(listingId)) return false;
    state = state.copyWith(
      pending: {...state.pending, listingId: 'sale_request'},
      clearMessage: true,
      clearFailure: true,
    );
    try {
      final payload = await ref
          .read(salesRepositoryProvider)
          .request(conversationId, body: {'listing_id': listingId});
      if (!ref.mounted) return false;
      _invalidateListingData();
      state = state.copyWith(
        pending: {...state.pending}..remove(listingId),
        message: payload.message ?? 'Sale confirmation requested.',
      );
      return true;
    } on AppFailure catch (error) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        pending: {...state.pending}..remove(listingId),
        failure: error,
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        pending: {...state.pending}..remove(listingId),
        failure: const AppFailure(FailureKind.server),
      );
      return false;
    }
  }

  Future<void> loadBuyerConversations(String listingId) async {
    if (!ref.read(chatEnabledProvider)) {
      state = state.copyWith(
        buyers: const [],
        buyersListingId: listingId,
        loadingBuyers: false,
      );
      return;
    }
    state = state.copyWith(
      buyers: const [],
      buyersListingId: listingId,
      loadingBuyers: true,
    );
    try {
      final repo = ref.read(chatRepositoryProvider);
      final buyers = <String, SellerBuyerConversation>{};
      var pages = 1;
      for (var page = 1; page <= pages; page++) {
        final payload = await repo.conversations(query: {'page': page});
        if (!ref.mounted || state.buyersListingId != listingId) return;
        if (page == 1) pages = payload.meta['last_page'] as int? ?? 1;
        for (final buyer in SellerBuyerConversation.listFromPayload(
          payload,
          listingId: listingId,
        )) {
          buyers[buyer.id] = buyer;
        }
        if (payload.rows.isEmpty) break;
      }
      state = state.copyWith(
        buyers: buyers.values.toList(growable: false),
        loadingBuyers: false,
      );
    } catch (_) {
      if (!ref.mounted || state.buyersListingId != listingId) return;
      state = state.copyWith(
        buyers: const [],
        buyersListingId: listingId,
        loadingBuyers: false,
      );
    }
  }
}
