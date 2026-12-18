import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/system_repository.dart';

class SystemRepositoryImpl implements SystemRepository {
  const SystemRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> configuration({Fields query = const {}}) =>
      remote.send(ApiEndpoint.systemConfiguration, segments: [], query: query);
}
