import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/locations_repository.dart';

class LocationsRepositoryImpl implements LocationsRepository {
  const LocationsRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> regions({Fields query = const {}}) =>
      remote.send(ApiEndpoint.locationsRegions, segments: [], query: query);
  @override
  Future<Payload> search({Fields query = const {}}) =>
      remote.send(ApiEndpoint.locationsSearch, segments: [], query: query);
}
