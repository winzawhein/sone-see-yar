import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/listings_repository.dart';

class ListingsRepositoryImpl implements ListingsRepository {
  const ListingsRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> featured({Fields query = const {}}) =>
      remote.send(ApiEndpoint.listingsFeatured, segments: [], query: query);
  @override
  Future<Payload> details(String id, {Fields query = const {}}) =>
      remote.send(ApiEndpoint.listingsDetails, segments: [id], query: query);
  @override
  Future<Payload> similar(String listing, {Fields query = const {}}) => remote
      .send(ApiEndpoint.listingsSimilar, segments: [listing], query: query);
  @override
  Future<Payload> contact(String listing, {Fields body = const {}}) =>
      remote.send(ApiEndpoint.listingsContact, segments: [listing], body: body);
}
