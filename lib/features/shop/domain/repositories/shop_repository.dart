import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class ShopRepository {
  Future<Payload> details(String id, {Fields query = const {}});
  Future<Payload> listings(String shop, {Fields query = const {}});
  Future<Payload> mine({Fields query = const {}});
  Future<Payload> update({Fields body = const {}});
  Future<Payload> uploadLogo({
    Fields body = const {},
    required Map<String, Upload> files,
  });
  Future<Payload> uploadCover({
    Fields body = const {},
    required Map<String, Upload> files,
  });
}
