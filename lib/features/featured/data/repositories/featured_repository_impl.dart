import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/featured_repository.dart';

class FeaturedRepositoryImpl implements FeaturedRepository {
  const FeaturedRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> packages({Fields query = const {}}) =>
      remote.send(ApiEndpoint.featuredPackages, segments: [], query: query);
  @override
  Future<Payload> promote(String listing, {Fields body = const {}}) =>
      remote.send(ApiEndpoint.featuredPromote, segments: [listing], body: body);
  @override
  Future<Payload> mine({Fields query = const {}}) =>
      remote.send(ApiEndpoint.featuredMine, segments: [], query: query);
  @override
  Future<Payload> offer({Fields query = const {}}) =>
      remote.send(ApiEndpoint.featuredOffer, segments: [], query: query);
}
