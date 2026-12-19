import 'package:sone_see_yar/shared/models/payload.dart';

import '../../../../shared/models/paged_state.dart';
import '../../../my_listings/domain/entities/my_listing.dart';

/// Typed helpers for favorites, backed by the existing payload repository.
extension FavoritesRepositoryTyped on FavoritesRepository {
  Future<PagedResult<FavoriteItem>> fetchFavorites({int page = 1}) async {
    final payload = await mine(query: {'page': page});
    return PagedResult(
      items: [
        for (final row in payload.rows)
          FavoriteItem.fromJson(row),
      ],
      meta: PaginationMeta.fromMap(payload.meta),
    );
  }

  Future<String?> removeFavorite(String listingId) async {
    final payload = await remove(listingId);
    return payload.message;
  }
}

abstract interface class FavoritesRepository {
  Future<Payload> add(String listing, {Fields body = const {}});
  Future<Payload> remove(String listing, {Fields body = const {}});
  Future<Payload> mine({Fields query = const {}});
}
