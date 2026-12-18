import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class DevicesRepository {
  Future<Payload> mine({Fields query = const {}});
  Future<Payload> register({Fields body = const {}});
  Future<Payload> remove(String id, {Fields body = const {}});
}
