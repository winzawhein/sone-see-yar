import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> preferences({Fields query = const {}}) =>
      remote.send(ApiEndpoint.settingsPreferences, segments: [], query: query);
  @override
  Future<Payload> update({Fields body = const {}}) =>
      remote.send(ApiEndpoint.settingsUpdate, segments: [], body: body);
}
