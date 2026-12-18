import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class OrdersRepository {
  Future<Payload> mine({Fields query = const {}});
  Future<Payload> details(String id, {Fields query = const {}});
  Future<Payload> paymentProof(
    String order, {
    Fields body = const {},
    required Map<String, Upload> files,
    required String idempotencyKey,
  });
  Future<Payload> cancel(String order, {Fields body = const {}});
  Future<Payload> create({
    Fields body = const {},
    required String idempotencyKey,
  });
}
