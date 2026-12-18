import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/search_repository.dart';

class SearchRepositoryImpl implements SearchRepository {
  const SearchRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> find({Fields query = const {}}) =>
      remote.send(ApiEndpoint.searchFind, segments: [], query: query);
}
