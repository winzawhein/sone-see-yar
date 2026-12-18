import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/favorites_repository.dart';

class FavoritesRepositoryImpl implements FavoritesRepository {
  const FavoritesRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> add(String listing, {Fields body = const {}}) =>
      remote.send(ApiEndpoint.favoritesAdd, segments: [listing], body: body);
  @override
  Future<Payload> remove(String listing, {Fields body = const {}}) =>
      remote.send(ApiEndpoint.favoritesRemove, segments: [listing], body: body);
  @override
  Future<Payload> mine({Fields query = const {}}) =>
      remote.send(ApiEndpoint.favoritesMine, segments: [], query: query);
}
