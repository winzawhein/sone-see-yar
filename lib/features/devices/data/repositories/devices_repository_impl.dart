import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/devices_repository.dart';

class DevicesRepositoryImpl implements DevicesRepository {
  const DevicesRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> mine({Fields query = const {}}) =>
      remote.send(ApiEndpoint.devicesMine, segments: [], query: query);
  @override
  Future<Payload> register({Fields body = const {}}) =>
      remote.send(ApiEndpoint.devicesRegister, segments: [], body: body);
  @override
  Future<Payload> remove(String id, {Fields body = const {}}) =>
      remote.send(ApiEndpoint.devicesRemove, segments: [id], body: body);
}
