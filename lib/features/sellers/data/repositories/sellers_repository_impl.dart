import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/sellers_repository.dart';

class SellersRepositoryImpl implements SellersRepository {
  const SellersRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> details(String id, {Fields query = const {}}) =>
      remote.send(ApiEndpoint.sellersDetails, segments: [id], query: query);
  @override
  Future<Payload> listings(String seller, {Fields query = const {}}) => remote
      .send(ApiEndpoint.sellersListings, segments: [seller], query: query);
}
