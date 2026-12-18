import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/pages_repository.dart';

class PagesRepositoryImpl implements PagesRepository {
  const PagesRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> details(String slug, {Fields query = const {}}) =>
      remote.send(ApiEndpoint.pagesDetails, segments: [slug], query: query);
}
