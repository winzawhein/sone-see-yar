import 'package:sone_see_yar/shared/models/payload.dart';

import '../../../../shared/models/paged_state.dart';
import '../entities/my_listing.dart';

abstract interface class MyListingsRepository {
  Future<Payload> mine({Fields query = const {}});
  Future<Payload> purchased({Fields query = const {}});
  Future<Payload> publish({
    Fields body = const {},
    required Map<String, Upload> files,
    required String idempotencyKey,
    Map<String, StreamUpload> streams = const {},
    void Function(int, int)? progress,
  });
  Future<Payload> details(String id, {Fields query = const {}});
  Future<Payload> update(String id, {Fields body = const {}});
  Future<Payload> remove(String id, {Fields body = const {}});
  Future<Payload> uploadImage(
    String listingId, {
    Fields body = const {},
    required Map<String, Upload> files,
  });
  Future<Payload> reorderImages(String listing, {Fields body = const {}});
  Future<Payload> deleteImage(
    String listingId,
    String id, {
    Fields body = const {},
  });
  Future<Payload> submit(String listing, {Fields body = const {}});
  Future<Payload> markSold(String listing, {Fields body = const {}});
  Future<Payload> deactivate(String listing, {Fields body = const {}});
  Future<Payload> activate(String listing, {Fields body = const {}});
}

class ListingMutation {
  const ListingMutation({required this.listing, this.message});
  final MyListing? listing;
  final String? message;
}

extension MyListingsRepositoryTyped on MyListingsRepository {
  Future<PagedResult<MyListing>> fetchListings({
    String? status,
    int page = 1,
    int perPage = 20,
  }) async {
    final payload = await mine(
      query: {'status': ?status, 'page': page, 'per_page': perPage},
    );
    return PagedResult(
      items: [for (final row in payload.rows) MyListing.fromJson(row)],
      meta: PaginationMeta.fromMap(payload.meta),
    );
  }

  Future<MyListing> fetchListing(String id) async =>
      MyListing.fromJson((await details(id)).data);

  Future<PagedResult<PurchasedListing>> fetchPurchased({
    int page = 1,
    int perPage = 20,
  }) async {
    final payload = await purchased(query: {'page': page, 'per_page': perPage});
    return PagedResult(
      items: [for (final row in payload.rows) PurchasedListing.fromJson(row)],
      meta: PaginationMeta.fromMap(payload.meta),
    );
  }

  Future<ListingMutation> deleteListing(String id) async {
    final payload = await remove(id);
    return ListingMutation(listing: null, message: payload.message);
  }

  Future<ListingMutation> markListingSold(String id) async {
    final payload = await markSold(id);
    return ListingMutation(
      listing: MyListing.fromJson(payload.data),
      message: payload.message,
    );
  }

  Future<ListingMutation> deactivateListing(String id) async {
    final payload = await deactivate(id);
    return ListingMutation(
      listing: MyListing.fromJson(payload.data),
      message: payload.message,
    );
  }

  Future<ListingMutation> activateListing(String id) async {
    final payload = await activate(id);
    return ListingMutation(
      listing: MyListing.fromJson(payload.data),
      message: payload.message,
    );
  }

  Future<ListingMutation> submitListing(String id) async {
    final payload = await submit(id);
    return ListingMutation(
      listing: MyListing.fromJson(payload.data),
      message: payload.message,
    );
  }
}
