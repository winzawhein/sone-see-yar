import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../core/services/session.dart';
import '../../../../core/validators/validators.dart';
import '../../../../shared/models/paged_state.dart';
import '../../../dashboard/application/controllers/dashboard_controller.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/orders_repository.dart';
import '../providers/orders_providers.dart';

final ordersControllerProvider = AsyncNotifierProvider.autoDispose
    .family<OrdersController, PagedState<Order>, String?>(
      OrdersController.new,
      retry: (_, _) => null,
    );

class OrdersController extends AsyncNotifier<PagedState<Order>> {
  OrdersController(this.status);
  final String? status;
  int _generation = 0;
  bool _loadingMore = false;

  @override
  Future<PagedState<Order>> build() async {
    if (!ref.watch(billingEnabledProvider)) {
      return const PagedState(disabled: true);
    }
    final result = await ref
        .read(ordersRepositoryProvider)
        .fetchOrders(status: status);
    return PagedState(items: result.items, meta: result.meta);
  }

  Future<void> refresh() async {
    if (!ref.read(billingEnabledProvider)) return;
    final generation = ++_generation;
    _loadingMore = false;
    final previous = state.value;
    try {
      final result = await ref
          .read(ordersRepositoryProvider)
          .fetchOrders(status: status);
      if (!ref.mounted || generation != _generation) return;
      state = AsyncData(PagedState(items: result.items, meta: result.meta));
    } catch (error, stackTrace) {
      if (!ref.mounted || generation != _generation) return;
      state = previous != null
          ? AsyncData(previous)
          : AsyncError(error, stackTrace);
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.disabled || _loadingMore || !current.hasMore) {
      return;
    }
    _loadingMore = true;
    final generation = _generation;
    state = AsyncData(
      current.copyWith(loadingMore: true, clearLoadMoreError: true),
    );
    try {
      final nextPage = current.meta!.currentPage + 1;
      final result = await ref
          .read(ordersRepositoryProvider)
          .fetchOrders(status: status, page: nextPage);
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      final ids = latest.items.map((e) => e.id).toSet();
      state = AsyncData(
        latest.copyWith(
          items: [
            ...latest.items,
            ...result.items.where((item) => ids.add(item.id)),
          ],
          meta: result.meta,
          loadingMore: false,
        ),
      );
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(loadingMore: false, loadMoreError: error),
      );
    } finally {
      _loadingMore = false;
    }
  }
}

class OrderActionResult {
  const OrderActionResult({
    this.success = false,
    this.order,
    this.message,
    this.failure,
    this.fieldErrors = const {},
  });

  final bool success;
  final Order? order;
  final String? message;
  final AppFailure? failure;
  final Map<String, List<String>> fieldErrors;
}

class OrderActionState {
  const OrderActionState({
    this.pending = const {},
    this.message,
    this.failure,
    this.fieldErrors = const {},
  });

  final Set<String> pending;
  final String? message;
  final AppFailure? failure;
  final Map<String, List<String>> fieldErrors;

  bool isPending(String action) => pending.contains(action);

  OrderActionState copyWith({
    Set<String>? pending,
    String? message,
    bool clearMessage = false,
    AppFailure? failure,
    bool clearFailure = false,
    Map<String, List<String>>? fieldErrors,
  }) => OrderActionState(
    pending: pending ?? this.pending,
    message: clearMessage ? null : (message ?? this.message),
    failure: clearFailure ? null : (failure ?? this.failure),
    fieldErrors: fieldErrors ?? this.fieldErrors,
  );
}

final orderActionProvider = NotifierProvider.autoDispose
    .family<OrderActionController, OrderActionState, String>(
      OrderActionController.new,
    );

final ordersFilterProvider =
    NotifierProvider.autoDispose<OrdersFilterController, String?>(
      OrdersFilterController.new,
    );

class OrdersFilterController extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String? status) {
    if (state != status) state = status;
  }
}

class OrderActionController extends Notifier<OrderActionState> {
  OrderActionController(this.orderId);
  final String orderId;

  @override
  OrderActionState build() => const OrderActionState();

  void clearFeedback() {
    state = state.copyWith(
      clearMessage: true,
      clearFailure: true,
      fieldErrors: const {},
    );
  }

  void begin(String action) {
    state = state.copyWith(
      pending: {...state.pending, action},
      clearMessage: true,
      clearFailure: true,
      fieldErrors: const {},
    );
  }

  void finish(
    String action, {
    String? message,
    AppFailure? failure,
    Map<String, List<String>> fieldErrors = const {},
    bool clearFailure = false,
  }) {
    state = state.copyWith(
      pending: {...state.pending}..remove(action),
      message: message,
      failure: failure,
      clearFailure: clearFailure,
      fieldErrors: fieldErrors,
    );
  }
}

final orderDetailControllerProvider = AsyncNotifierProvider.autoDispose
    .family<OrderDetailController, Order, String>(
      OrderDetailController.new,
      retry: (_, _) => null,
    );

class OrderDetailController extends AsyncNotifier<Order> {
  OrderDetailController(this.orderId);
  final String orderId;

  String? _proofFingerprint;
  String? _proofKey;
  bool _busy = false;

  @override
  Future<Order> build() async {
    if (!ref.read(billingEnabledProvider)) {
      throw const AppFailure(FailureKind.notFound, status: 404);
    }
    final token = ref.watch(sessionTokenProvider);
    if (token == null) {
      throw const AppFailure(FailureKind.unauthorized, status: 401);
    }
    return ref.read(ordersRepositoryProvider).fetchOrder(orderId);
  }

  Future<void> refresh() async {
    final result = await AsyncValue.guard(
      () => ref.read(ordersRepositoryProvider).fetchOrder(orderId),
    );
    if (!ref.mounted) return;
    state = result;
  }

  Future<OrderActionResult> submitProof({
    required PickedImage image,
    required int? paymentMethodId,
    required String transactionRef,
    required String paidAmountInput,
  }) async {
    if (_busy) {
      return const OrderActionResult(
        failure: AppFailure(FailureKind.validation, code: 'IN_PROGRESS'),
      );
    }
    final uploads = ref.read(appConfigProvider).value?.uploads;
    final imageError = validatePickedImage(
      image,
      maxSizeKb: uploads?.maxImageSizeKb ?? 10240,
      allowedExtensions:
          uploads?.allowedImageTypes ??
          const ['jpg', 'jpeg', 'png', 'webp', 'heic'],
    );
    final errors = <String, List<String>>{};
    if (imageError != null) errors['image'] = [imageError];
    final methodError = validatePaymentMethodId(paymentMethodId);
    if (methodError != null) errors['payment_method_id'] = [methodError];
    final refError = validateTransactionRef(transactionRef);
    if (refError != null) errors['transaction_ref'] = [refError];
    final amountError = validatePaidAmount(paidAmountInput);
    if (amountError != null) errors['paid_amount'] = [amountError];
    if (errors.isNotEmpty) {
      final failure = AppFailure(
        FailureKind.validation,
        code: 'VALIDATION_ERROR',
        details: errors,
      );
      ref
          .read(orderActionProvider(orderId).notifier)
          .finish(
            'proof',
            failure: failure,
            fieldErrors: errors,
          );
      return OrderActionResult(failure: failure, fieldErrors: errors);
    }
    final amount = int.parse(paidAmountInput.trim());
    final trimmedRef = transactionRef.trim();
    final fingerprint = jsonEncode([
      orderId,
      paymentMethodId,
      trimmedRef,
      amount,
      image.name,
      image.bytes.length,
    ]);
    if (_proofFingerprint != fingerprint || _proofKey == null) {
      _proofFingerprint = fingerprint;
      _proofKey = const Uuid().v4();
    }
    final action = ref.read(orderActionProvider(orderId).notifier);
    action.begin('proof');
    _busy = true;
    try {
      final result = await ref
          .read(ordersRepositoryProvider)
          .submitPaymentProof(
            orderId: orderId,
            files: {
              'image': (name: image.name, bytes: image.bytes),
            },
            paymentMethodId: paymentMethodId!,
            transactionRef: trimmedRef,
            paidAmount: amount,
            idempotencyKey: _proofKey!,
          );
      if (!ref.mounted) {
        return OrderActionResult(success: true, order: result.order);
      }
      _proofFingerprint = null;
      _proofKey = null;
      state = AsyncData(result.order);
      ref.invalidate(privateProofImageProvider);
      ref.invalidate(ordersControllerProvider);
      ref.invalidate(dashboardControllerProvider);
      final message = result.message ?? 'Payment proof submitted.';
      action.finish('proof', message: message, clearFailure: true);
      return OrderActionResult(
        success: true,
        order: result.order,
        message: message,
      );
    } on AppFailure catch (error) {
      if (!ref.mounted) return OrderActionResult(failure: error);
      final mapped = mapFailure(error);
      if (error.code == 'ORDER_INVALID_STATE' || error.status == 404) {
        await refresh();
      }
      if (error.isValidation) {
        _proofFingerprint = null;
        _proofKey = null;
      }
      action.finish(
        'proof',
        failure: error,
        fieldErrors: mapped.fieldErrors,
      );
      return OrderActionResult(
        failure: error,
        fieldErrors: mapped.fieldErrors,
        message: mapped.formMessage,
      );
    } catch (_) {
      if (!ref.mounted) {
        return const OrderActionResult(
          failure: AppFailure(FailureKind.server),
        );
      }
      const failure = AppFailure(FailureKind.server);
      action.finish('proof', failure: failure);
      return const OrderActionResult(failure: failure);
    } finally {
      _busy = false;
    }
  }

  Future<OrderActionResult> cancel() async {
    if (_busy) {
      return const OrderActionResult(
        failure: AppFailure(FailureKind.validation, code: 'IN_PROGRESS'),
      );
    }
    final action = ref.read(orderActionProvider(orderId).notifier);
    action.begin('cancel');
    _busy = true;
    try {
      final result = await ref
          .read(ordersRepositoryProvider)
          .cancelOrder(orderId);
      if (!ref.mounted) {
        return OrderActionResult(success: true, order: result.order);
      }
      state = AsyncData(result.order);
      ref.invalidate(ordersControllerProvider);
      ref.invalidate(dashboardControllerProvider);
      final message = result.message ?? 'Order cancelled.';
      action.finish('cancel', message: message, clearFailure: true);
      return OrderActionResult(
        success: true,
        order: result.order,
        message: message,
      );
    } on AppFailure catch (error) {
      if (!ref.mounted) return OrderActionResult(failure: error);
      final mapped = mapFailure(error);
      if (error.code == 'ORDER_INVALID_STATE' || error.status == 404) {
        await refresh();
      }
      action.finish(
        'cancel',
        failure: error,
        fieldErrors: mapped.fieldErrors,
      );
      return OrderActionResult(
        failure: error,
        message: mapped.formMessage,
        fieldErrors: mapped.fieldErrors,
      );
    } catch (_) {
      if (!ref.mounted) {
        return const OrderActionResult(
          failure: AppFailure(FailureKind.server),
        );
      }
      const failure = AppFailure(FailureKind.server);
      action.finish('cancel', failure: failure);
      return const OrderActionResult(failure: failure);
    } finally {
      _busy = false;
    }
  }
}

/// Loads the private payment-proof image with the Bearer header.
final privateProofImageProvider =
    FutureProvider.autoDispose.family<Uint8List, String>((ref, url) async {
      final token = ref.watch(sessionTokenProvider);
      if (token == null) {
        throw const AppFailure(FailureKind.unauthorized, status: 401);
      }
      final dio = ref.read(apiClientProvider);
      try {
        final response = await dio.get<List<int>>(
          url,
          options: Options(
            responseType: ResponseType.bytes,
            extra: {'private': true},
            headers: {'Accept': 'image/webp,image/*,*/*'},
          ),
        );
        final data = response.data;
        if (data == null) {
          throw const AppFailure(FailureKind.invalidResponse);
        }
        return Uint8List.fromList(data);
      } on DioException catch (error) {
        final status = error.response?.statusCode;
        if (status == 401) {
          throw const AppFailure(
            FailureKind.unauthorized,
            status: 401,
            code: 'UNAUTHENTICATED',
          );
        }
        if (status == 404) {
          throw const AppFailure(FailureKind.notFound, status: 404);
        }
        if (error.response == null) {
          throw const AppFailure(FailureKind.offline);
        }
        throw AppFailure(FailureKind.server, status: status);
      }
    }, retry: (_, _) => null);
