import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/categories_repository.dart';

class CategoriesRepositoryImpl implements CategoriesRepository {
  const CategoriesRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> all({Fields query = const {}}) =>
      remote.send(ApiEndpoint.categoriesAll, segments: [], query: query);
  @override
  Future<Payload> details(String id, {Fields query = const {}}) =>
      remote.send(ApiEndpoint.categoriesDetails, segments: [id], query: query);
}
