import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class SettingsRepository {
  Future<Payload> preferences({Fields query = const {}});
  Future<Payload> update({Fields body = const {}});
}
