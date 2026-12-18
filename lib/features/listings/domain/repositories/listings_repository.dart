import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class ListingsRepository {
  Future<Payload> featured({Fields query = const {}});
  Future<Payload> details(String id, {Fields query = const {}});
  Future<Payload> similar(String listing, {Fields query = const {}});
  Future<Payload> contact(String listing, {Fields body = const {}});
}
