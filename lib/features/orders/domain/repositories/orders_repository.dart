import 'package:sone_see_yar/shared/models/payload.dart';

import '../../../../shared/models/paged_state.dart';
import '../entities/order.dart';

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

extension OrdersRepositoryTyped on OrdersRepository {
  Future<PagedResult<Order>> fetchOrders({
    String? status,
    int page = 1,
  }) async {
    final payload = await mine(
      query: {
        if (status != null && status.isNotEmpty) 'status': status,
        'page': page,
      },
    );
    return PagedResult(
      items: [for (final row in payload.rows) Order.fromJson(row)],
      meta: PaginationMeta.fromMap(payload.meta),
    );
  }

  Future<Order> fetchOrder(String id) async =>
      Order.fromJson((await details(id)).data);

  Future<Order> createFeaturedOrder({
    required int packageId,
    required String listingId,
    required String idempotencyKey,
  }) async {
    final payload = await create(
      idempotencyKey: idempotencyKey,
      body: {
        'type': 'featured',
        'featured_package_id': packageId,
        'listing_id': listingId,
      },
    );
    return Order.fromJson(payload.data);
  }

  Future<({Order order, String? message})> submitPaymentProof({
    required String orderId,
    required Map<String, Upload> files,
    required int paymentMethodId,
    required String transactionRef,
    required int paidAmount,
    required String idempotencyKey,
  }) async {
    final payload = await paymentProof(
      orderId,
      files: files,
      idempotencyKey: idempotencyKey,
      body: {
        'payment_method_id': paymentMethodId,
        'transaction_ref': transactionRef.trim(),
        'paid_amount': paidAmount,
      },
    );
    return (order: Order.fromJson(payload.data), message: payload.message);
  }

  Future<({Order order, String? message})> cancelOrder(String orderId) async {
    final payload = await cancel(orderId);
    return (order: Order.fromJson(payload.data), message: payload.message);
  }
}
