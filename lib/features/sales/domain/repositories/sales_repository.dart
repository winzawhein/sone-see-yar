import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class SalesRepository {
  Future<Payload> status(String conversationId, {Fields query = const {}});
  Future<Payload> request(String conversationId, {Fields body = const {}});
  Future<Payload> confirm(String conversation, {Fields body = const {}});
}
