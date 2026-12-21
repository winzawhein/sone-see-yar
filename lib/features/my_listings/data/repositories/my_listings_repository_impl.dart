import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/my_listings_repository.dart';

class MyListingsRepositoryImpl implements MyListingsRepository {
  const MyListingsRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> mine({Fields query = const {}}) =>
      remote.send(ApiEndpoint.myListingsMine, segments: [], query: query);
  @override
  Future<Payload> purchased({Fields query = const {}}) =>
      remote.send(ApiEndpoint.myListingsPurchased, segments: [], query: query);
  @override
  Future<Payload> publish({
    Fields body = const {},
    required Map<String, Upload> files,
    required String idempotencyKey,
    Map<String, StreamUpload> streams = const {},
    void Function(int, int)? progress,
  }) => remote.send(
    ApiEndpoint.myListingsPublish,
    segments: [],
    body: body,
    files: files,
    key: idempotencyKey,
    streams: streams,
    progress: progress,
  );
  @override
  Future<Payload> details(String id, {Fields query = const {}}) =>
      remote.send(ApiEndpoint.myListingsDetails, segments: [id], query: query);
  @override
  Future<Payload> update(String id, {Fields body = const {}}) =>
      remote.send(ApiEndpoint.myListingsUpdate, segments: [id], body: body);
  @override
  Future<Payload> remove(String id, {Fields body = const {}}) =>
      remote.send(ApiEndpoint.myListingsRemove, segments: [id], body: body);
  @override
  Future<Payload> uploadImage(
    String listingId, {
    Fields body = const {},
    required Map<String, Upload> files,
  }) => remote.send(
    ApiEndpoint.myListingsUploadImage,
    segments: [listingId],
    body: body,
    files: files,
  );
  @override
  Future<Payload> reorderImages(String listing, {Fields body = const {}}) =>
      remote.send(
        ApiEndpoint.myListingsReorderImages,
        segments: [listing],
        body: body,
      );
  @override
  Future<Payload> deleteImage(
    String listingId,
    String id, {
    Fields body = const {},
  }) => remote.send(
    ApiEndpoint.myListingsDeleteImage,
    segments: [listingId, id],
    body: body,
  );
  @override
  Future<Payload> submit(String listing, {Fields body = const {}}) => remote
      .send(ApiEndpoint.myListingsSubmit, segments: [listing], body: body);
  @override
  Future<Payload> markSold(String listing, {Fields body = const {}}) => remote
      .send(ApiEndpoint.myListingsMarkSold, segments: [listing], body: body);
  @override
  Future<Payload> deactivate(String listing, {Fields body = const {}}) => remote
      .send(ApiEndpoint.myListingsDeactivate, segments: [listing], body: body);
  @override
  Future<Payload> activate(String listing, {Fields body = const {}}) => remote
      .send(ApiEndpoint.myListingsActivate, segments: [listing], body: body);
}
