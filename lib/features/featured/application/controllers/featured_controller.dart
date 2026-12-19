import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../dashboard/application/controllers/dashboard_controller.dart';
import '../../../my_listings/application/controllers/my_listings_controller.dart';
import '../../../my_listings/application/providers/my_listings_providers.dart';
import '../../../my_listings/domain/entities/my_listing.dart';
import '../../../orders/application/controllers/orders_controller.dart';
import '../../../orders/application/providers/orders_providers.dart';
import '../../../orders/domain/entities/order.dart';
import '../../../profile/application/controllers/profile_controller.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../../featured/domain/entities/featured.dart';
import '../../../featured/domain/repositories/featured_repository.dart';
import '../../../my_listings/domain/repositories/my_listings_repository.dart';
import '../../../orders/domain/repositories/orders_repository.dart';
import '../providers/featured_providers.dart';

/// Legacy summary provider kept for older pages/invalidation targets.
final featuredOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(featuredRepositoryProvider).mine();
  return result.summaries(
    ['listing.title', 'title'],
    ['status_label', 'status'],
  );
}, retry: (_, _) => null);

final featureOfferProvider =
    FutureProvider.autoDispose<FeaturedOffer>((ref) async {
      return ref.watch(featuredRepositoryProvider).fetchOffer();
    }, retry: (_, _) => null);

final featuredPackagesProvider = FutureProvider.autoDispose<List<FeaturedPackage>>(
  (ref) async {
    if (!ref.watch(billingEnabledProvider)) return const [];
    return ref.read(featuredRepositoryProvider).fetchPackages();
  },
  retry: (_, _) => null,
);

class FeatureSheetState {
  const FeatureSheetState({
    this.offer,
    this.packages = const [],
    this.listing,
    this.loading = false,
    this.submitting = false,
    this.submittingPackageId,
    this.requestId,
    this.message,
    this.failure,
    this.packagesUnavailable = false,
  });

  final FeaturedOffer? offer;
  final List<FeaturedPackage> packages;
  final MyListing? listing;
  final bool loading;
  final bool submitting;
  final int? submittingPackageId;
  final String? requestId;
  final String? message;
  final AppFailure? failure;
  final bool packagesUnavailable;

  bool get canRedeem =>
      offer != null && offer!.hasEnoughPoints && !submitting;

  FeatureSheetState copyWith({
    FeaturedOffer? offer,
    List<FeaturedPackage>? packages,
    MyListing? listing,
    bool? loading,
    bool? submitting,
    int? submittingPackageId,
    bool clearSubmittingPackage = false,
    String? requestId,
    bool clearRequestId = false,
    String? message,
    bool clearMessage = false,
    AppFailure? failure,
    bool clearFailure = false,
    bool? packagesUnavailable,
  }) => FeatureSheetState(
    offer: offer ?? this.offer,
    packages: packages ?? this.packages,
    listing: listing ?? this.listing,
    loading: loading ?? this.loading,
    submitting: submitting ?? this.submitting,
    submittingPackageId: clearSubmittingPackage
        ? null
        : (submittingPackageId ?? this.submittingPackageId),
    requestId: clearRequestId ? null : (requestId ?? this.requestId),
    message: clearMessage ? null : (message ?? this.message),
    failure: clearFailure ? null : (failure ?? this.failure),
    packagesUnavailable: packagesUnavailable ?? this.packagesUnavailable,
  );
}

final featureListingControllerProvider = AsyncNotifierProvider.autoDispose
    .family<FeatureListingController, FeatureSheetState, String>(
      FeatureListingController.new,
      retry: (_, _) => null,
    );

class FeatureListingController extends AsyncNotifier<FeatureSheetState> {
  FeatureListingController(this.listingId);
  final String listingId;

  final Map<int, String> _packageKeys = {};
  String? _requestId;

  @override
  Future<FeatureSheetState> build() async {
    final billing = ref.watch(billingEnabledProvider);
    final featured = ref.watch(featuredRepositoryProvider);
    final offer = await featured.fetchOffer();
    List<FeaturedPackage> packages = const [];
    var packagesUnavailable = false;
    if (billing) {
      try {
        packages = await featured.fetchPackages();
      } on AppFailure catch (error) {
        if (error.status == 404) {
          packagesUnavailable = true;
        }
      } catch (_) {
        packagesUnavailable = true;
      }
    }
    MyListing? listing;
    try {
      listing = await ref
          .read(myListingsRepositoryProvider)
          .fetchListing(listingId);
    } catch (_) {
      listing = null;
    }
    return FeatureSheetState(
      offer: offer,
      packages: packages,
      listing: listing,
      packagesUnavailable: packagesUnavailable,
    );
  }

  Future<void> refreshOffer() async {
    try {
      final offer = await ref.read(featuredRepositoryProvider).fetchOffer();
      if (!ref.mounted) return;
      final current = state.value;
      if (current != null) {
        state = AsyncData(current.copyWith(offer: offer));
      }
    } catch (_) {
      /* Keep current offer; error surfaced by caller. */
    }
  }

  Future<bool> redeem() async {
    final current = state.value;
    final offer = current?.offer;
    if (current == null || offer == null || current.submitting) return false;
    if (!offer.hasEnoughPoints) {
      state = AsyncData(
        current.copyWith(
          message: 'You do not have enough points.',
          failure: const AppFailure(
            FailureKind.validation,
            status: 400,
            code: 'INSUFFICIENT_POINTS',
          ),
        ),
      );
      return false;
    }
    final requestId = _requestId ??= const Uuid().v4();
    state = AsyncData(
      current.copyWith(
        submitting: true,
        requestId: requestId,
        clearMessage: true,
        clearFailure: true,
      ),
    );
    try {
      final result = await ref
          .read(featuredRepositoryProvider)
          .redeemFeature(
            listingId: listingId,
            requestId: requestId,
            pointsCost: offer.pointsCost,
            durationDays: offer.durationDays,
            currentFeatureId: offer.currentFeatureId,
          );
      if (!ref.mounted) return false;
      _requestId = null;
      final updatedOffer = offer.copyWith(pointsBalance: result.pointsBalance);
      ref.invalidate(featureOfferProvider);
      ref.read(profileOverviewProvider.notifier).applyPointsBalance(
        result.pointsBalance,
      );
      ref.invalidate(myListingsProvider);
      ref.invalidate(myListingsCountsProvider);
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          offer: updatedOffer,
          submitting: false,
          clearRequestId: true,
          message: 'Listing featured.',
        ),
      );
      return true;
    } on AppFailure catch (error) {
      if (!ref.mounted) return false;
      final mapped = mapFailure(error);
      final latest = state.value ?? current;
      if (error.code == 'FEATURE_OFFER_CHANGED' ||
          error.code == 'INSUFFICIENT_POINTS') {
        _requestId = null;
        final fromDetails = FeaturedOffer.tryFromDetails(error.details);
        FeaturedOffer? nextOffer = fromDetails;
        if (nextOffer == null) {
          try {
            nextOffer = await ref
                .read(featuredRepositoryProvider)
                .fetchOffer();
          } catch (_) {
            nextOffer = null;
          }
        }
        if (!ref.mounted) return false;
        state = AsyncData(
          (state.value ?? latest).copyWith(
            offer: nextOffer ?? offer,
            submitting: false,
            clearRequestId: true,
            message: mapped.formMessage ??
                (error.code == 'INSUFFICIENT_POINTS'
                    ? 'You do not have enough points.'
                    : 'The offer changed. Review the new price.'),
            failure: error,
          ),
        );
        return false;
      }
      final keepRequestId =
          error.isOffline ||
          error.kind == FailureKind.server ||
          error.kind == FailureKind.rateLimited;
      if (!keepRequestId) _requestId = null;
      state = AsyncData(
        latest.copyWith(
          submitting: false,
          requestId: keepRequestId ? requestId : null,
          clearRequestId: !keepRequestId,
          message: mapped.formMessage,
          failure: error,
        ),
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          submitting: false,
          message: 'Could not connect. Try again.',
          failure: const AppFailure(FailureKind.server),
        ),
      );
      return false;
    }
  }

  Future<Order?> buyPackage(FeaturedPackage package) async {
    final current = state.value;
    if (current == null || current.submitting) return null;
    if (!ref.read(billingEnabledProvider)) return null;
    final key = _packageKeys[package.id] ??= const Uuid().v4();
    state = AsyncData(
      current.copyWith(
        submitting: true,
        submittingPackageId: package.id,
        clearMessage: true,
        clearFailure: true,
      ),
    );
    try {
      final order = await ref
          .read(ordersRepositoryProvider)
          .createFeaturedOrder(
            packageId: package.id,
            listingId: listingId,
            idempotencyKey: key,
          );
      if (!ref.mounted) return order;
      _packageKeys.remove(package.id);
      ref.invalidate(ordersControllerProvider);
      ref.invalidate(orderDetailControllerProvider(order.id));
      ref.invalidate(dashboardControllerProvider);
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          submitting: false,
          clearSubmittingPackage: true,
          message: 'Order created.',
        ),
      );
      return order;
    } on AppFailure catch (error) {
      if (!ref.mounted) return null;
      final mapped = mapFailure(error);
      final latest = state.value ?? current;
      if (error.status == 404) {
        state = AsyncData(
          latest.copyWith(
            submitting: false,
            clearSubmittingPackage: true,
            packages: const [],
            packagesUnavailable: true,
            message: mapped.formMessage,
            failure: error,
          ),
        );
        return null;
      }
      if (error.kind == FailureKind.validation || error.code == 'LISTING_NOT_ACTIVE') {
        _packageKeys.remove(package.id);
      }
      state = AsyncData(
        latest.copyWith(
          submitting: false,
          clearSubmittingPackage: true,
          message: mapped.formMessage,
          failure: error,
        ),
      );
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          submitting: false,
          clearSubmittingPackage: true,
          message: 'Could not create order. Try again.',
          failure: const AppFailure(FailureKind.server),
        ),
      );
      return null;
    }
  }

  void clearFeedback() {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(clearMessage: true, clearFailure: true));
  }
}
