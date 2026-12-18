import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class SellersRepository {
  Future<Payload> details(String id, {Fields query = const {}});
  Future<Payload> listings(String seller, {Fields query = const {}});
}
