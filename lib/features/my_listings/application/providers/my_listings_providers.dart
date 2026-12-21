import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/shared/models/paged_state.dart';

import '../../../favorites/application/providers/favorites_providers.dart';
import '../../domain/entities/my_listing.dart';
import '../../domain/repositories/my_listings_repository.dart';
import '../../data/repositories/my_listings_repository_impl.dart';

final myListingsRepositoryProvider = Provider<MyListingsRepository>(
  (ref) => MyListingsRepositoryImpl(ref.watch(remoteSourceProvider)),
);

class MyListingsCounts {
  const MyListingsCounts({
    required this.publicCount,
    required this.favoritesCount,
    required this.purchasedCount,
    required this.privateCount,
    required this.soldCount,
    required this.rejectedCount,
    required this.publishingItems,
  });

  final int publicCount;
  final int favoritesCount;
  final int purchasedCount;
  final int privateCount;
  final int soldCount;
  final int rejectedCount;
  final List<MyListing> publishingItems;
}

final myListingsCountsProvider =
    FutureProvider.autoDispose<MyListingsCounts>((ref) async {
      final token = ref.watch(sessionTokenProvider);
      if (token == null) {
        throw const AppFailure(FailureKind.unauthorized, status: 401);
      }
      final repo = ref.watch(myListingsRepositoryProvider);
      final favoritesRepo = ref.watch(favoritesRepositoryProvider);

      Future<int> totalFor(String status) async {
        final payload = await repo.mine(
          query: {'status': status, 'per_page': 1, 'page': 1},
        );
        return PaginationMeta.fromMap(payload.meta).total;
      }

      final results = await Future.wait<Object?>([
        totalFor('active'),
        totalFor('inactive'),
        totalFor('sold'),
        totalFor('removed'),
        favoritesRepo.mine(query: {'page': 1}).then(
          (payload) => PaginationMeta.fromMap(payload.meta).total,
        ),
        repo.purchased(query: {'page': 1, 'per_page': 1}).then(
          (payload) => PaginationMeta.fromMap(payload.meta).total,
        ),
        repo.fetchListings(page: 1, perPage: 50),
      ]);
      final active = results[0] as int;
      final inactive = results[1] as int;
      final sold = results[2] as int;
      final removed = results[3] as int;
      final favorites = results[4] as int;
      final purchased = results[5] as int;
      final firstPage = results[6] as PagedResult<MyListing>;
      final publishing = firstPage.items
          .where((item) => item.publishing != null)
          .toList();
      return MyListingsCounts(
        publicCount: active + publishing.length,
        favoritesCount: favorites,
        purchasedCount: purchased,
        privateCount: inactive,
        soldCount: sold,
        rejectedCount: removed,
        publishingItems: publishing,
      );
    }, retry: (_, _) => null);
