import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/shop_repository.dart';

class ShopRepositoryImpl implements ShopRepository {
  const ShopRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> details(String id, {Fields query = const {}}) =>
      remote.send(ApiEndpoint.shopDetails, segments: [id], query: query);
  @override
  Future<Payload> listings(String shop, {Fields query = const {}}) =>
      remote.send(ApiEndpoint.shopListings, segments: [shop], query: query);
  @override
  Future<Payload> mine({Fields query = const {}}) =>
      remote.send(ApiEndpoint.shopMine, segments: [], query: query);
  @override
  Future<Payload> update({Fields body = const {}}) =>
      remote.send(ApiEndpoint.shopUpdate, segments: [], body: body);
  @override
  Future<Payload> uploadLogo({
    Fields body = const {},
    required Map<String, Upload> files,
  }) => remote.send(
    ApiEndpoint.shopUploadLogo,
    segments: [],
    body: body,
    files: files,
  );
  @override
  Future<Payload> uploadCover({
    Fields body = const {},
    required Map<String, Upload> files,
  }) => remote.send(
    ApiEndpoint.shopUploadCover,
    segments: [],
    body: body,
    files: files,
  );
}
