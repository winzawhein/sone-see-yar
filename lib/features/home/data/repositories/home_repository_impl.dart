import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/home_repository.dart';

class HomeRepositoryImpl implements HomeRepository {
  const HomeRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> feed({Fields query = const {}}) =>
      remote.send(ApiEndpoint.homeFeed, segments: [], query: query);
}
