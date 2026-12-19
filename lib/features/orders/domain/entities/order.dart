import '../../../../core/utils/dto_parse.dart';
import '../../../../shared/models/payload.dart';

enum OrderStatus {
  awaitingPayment,
  underReview,
  paid,
  rejected,
  cancelled,
  unknown;

  static OrderStatus parse(Object? raw) => switch (raw) {
    'awaiting_payment' => awaitingPayment,
    'under_review' => underReview,
    'paid' => paid,
    'rejected' => rejected,
    'cancelled' => cancelled,
    _ => unknown,
  };
}

class PaymentMethod {
  const PaymentMethod({
    required this.id,
    required this.name,
    required this.type,
    this.accountName,
    this.accountNumber,
    this.instructions,
    this.logoUrl,
  });

  final int id;
  final String name;
  final String type;
  final String? accountName;
  final String? accountNumber;
  final String? instructions;
  final String? logoUrl;

  static PaymentMethod fromJson(Object? raw) {
    final map = asMap(raw, 'payment method');
    return PaymentMethod(
      id: asInt(map, 'id'),
      name: asString(map, 'name', label: 'payment method'),
      type: asOptionalString(map, 'type') ?? 'manual',
      accountName: asOptionalString(map, 'account_name'),
      accountNumber: asOptionalString(map, 'account_number'),
      instructions: asOptionalString(map, 'instructions'),
      logoUrl: asOptionalString(map, 'logo_url'),
    );
  }
}

class OrderListingRef {
  const OrderListingRef({required this.id, required this.title});
  final String id;
  final String title;

  static OrderListingRef fromJson(Object? raw) {
    final map = asMap(raw, 'order listing');
    return OrderListingRef(
      id: asString(map, 'id', label: 'order listing'),
      title: asOptionalString(map, 'title') ?? '',
    );
  }
}

class OrderCan {
  const OrderCan({this.uploadProof = false, this.cancel = false});
  final bool uploadProof;
  final bool cancel;

  static OrderCan fromJson(Object? raw) {
    if (raw is! Fields) return const OrderCan();
    return OrderCan(
      uploadProof: asBool(raw, 'upload_proof'),
      cancel: asBool(raw, 'cancel'),
    );
  }
}

class Order {
  const Order({
    required this.id,
    required this.orderNo,
    required this.type,
    required this.typeLabel,
    required this.itemName,
    required this.amount,
    required this.amountDisplay,
    required this.status,
    required this.statusLabel,
    required this.can,
    this.durationDays,
    this.listing,
    this.paymentMethod,
    this.paymentMethods = const [],
    this.transactionRef,
    this.paidAmount,
    this.paidAmountDisplay,
    this.proofImageUrl,
    this.proofSubmittedAt,
    this.rejectionReason,
    this.payBefore,
    this.paidAt,
    this.cancelledAt,
    this.createdAt,
  });

  final String id;
  final String orderNo;
  final String type;
  final String typeLabel;
  final String itemName;
  final int? durationDays;
  final OrderListingRef? listing;
  final int amount;
  final String amountDisplay;
  final OrderStatus status;
  final String statusLabel;
  final PaymentMethod? paymentMethod;
  final List<PaymentMethod> paymentMethods;
  final String? transactionRef;
  final int? paidAmount;
  final String? paidAmountDisplay;
  final String? proofImageUrl;
  final DateTime? proofSubmittedAt;
  final String? rejectionReason;
  final DateTime? payBefore;
  final DateTime? paidAt;
  final DateTime? cancelledAt;
  final DateTime? createdAt;
  final OrderCan can;

  static Order fromJson(Object? raw) {
    final map = asMap(raw, 'order');
    final listing = map['listing'];
    final method = map['payment_method'];
    final methods = map['payment_methods'];
    return Order(
      id: asString(map, 'id', label: 'order'),
      orderNo: asString(map, 'order_no', label: 'order'),
      type: asOptionalString(map, 'type') ?? '',
      typeLabel: asOptionalString(map, 'type_label') ?? '',
      itemName: asOptionalString(map, 'item_name') ?? '',
      durationDays: asOptionalInt(map, 'duration_days'),
      listing: listing is Fields ? OrderListingRef.fromJson(listing) : null,
      amount: asOptionalInt(map, 'amount') ?? 0,
      amountDisplay: asOptionalString(map, 'amount_display') ?? '',
      status: OrderStatus.parse(map['status']),
      statusLabel: asOptionalString(map, 'status_label') ?? '',
      paymentMethod: method is Fields ? PaymentMethod.fromJson(method) : null,
      paymentMethods: asMapList(methods, 'payment methods')
          .map(PaymentMethod.fromJson)
          .toList(),
      transactionRef: asOptionalString(map, 'transaction_ref'),
      paidAmount: asOptionalInt(map, 'paid_amount'),
      paidAmountDisplay: asOptionalString(map, 'paid_amount_display'),
      proofImageUrl: asOptionalString(map, 'proof_image_url'),
      proofSubmittedAt: asOptionalDate(map, 'proof_submitted_at'),
      rejectionReason: asOptionalString(map, 'rejection_reason'),
      payBefore: asOptionalDate(map, 'pay_before'),
      paidAt: asOptionalDate(map, 'paid_at'),
      cancelledAt: asOptionalDate(map, 'cancelled_at'),
      createdAt: asOptionalDate(map, 'created_at'),
      can: OrderCan.fromJson(map['can']),
    );
  }
}

