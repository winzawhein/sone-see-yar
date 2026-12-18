import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/orders_repository.dart';

class OrdersRepositoryImpl implements OrdersRepository {
  const OrdersRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> mine({Fields query = const {}}) =>
      remote.send(ApiEndpoint.ordersMine, segments: [], query: query);
  @override
  Future<Payload> details(String id, {Fields query = const {}}) =>
      remote.send(ApiEndpoint.ordersDetails, segments: [id], query: query);
  @override
  Future<Payload> paymentProof(
    String order, {
    Fields body = const {},
    required Map<String, Upload> files,
    required String idempotencyKey,
  }) => remote.send(
    ApiEndpoint.ordersPaymentProof,
    segments: [order],
    body: body,
    files: files,
    key: idempotencyKey,
  );
  @override
  Future<Payload> cancel(String order, {Fields body = const {}}) =>
      remote.send(ApiEndpoint.ordersCancel, segments: [order], body: body);
  @override
  Future<Payload> create({
    Fields body = const {},
    required String idempotencyKey,
  }) => remote.send(
    ApiEndpoint.ordersCreate,
    segments: [],
    body: body,
    key: idempotencyKey,
  );
}
