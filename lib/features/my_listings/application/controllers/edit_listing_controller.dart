import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../core/services/session.dart';
import '../../../marketplace/application/controllers/storefront.dart';
import '../../../marketplace/application/providers/catalog_providers.dart';
import '../../../profile/application/controllers/profile_controller.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../providers/my_listings_providers.dart';
import 'my_listings_controller.dart';

final listingForEditProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) async {
      final token = ref.watch(sessionTokenProvider);
      if (token == null) {
        throw const AppFailure(FailureKind.unauthorized, status: 401);
      }
      final payload = await ref.watch(myListingsRepositoryProvider).details(id);
      return payload.object;
    }, retry: (_, _) => null);

class EditListingActionState {
  const EditListingActionState({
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
  bool get busy => pending.isNotEmpty;

  EditListingActionState copyWith({
    Set<String>? pending,
    String? message,
    bool clearMessage = false,
    AppFailure? failure,
    bool clearFailure = false,
    Map<String, List<String>>? fieldErrors,
  }) => EditListingActionState(
    pending: pending ?? this.pending,
    message: clearMessage ? null : (message ?? this.message),
    failure: clearFailure ? null : (failure ?? this.failure),
    fieldErrors: fieldErrors ?? this.fieldErrors,
  );
}

final editListingControllerProvider = NotifierProvider.autoDispose
    .family<EditListingController, EditListingActionState, String>(
      EditListingController.new,
    );

class EditListingController extends Notifier<EditListingActionState> {
  EditListingController(this.listingId);

  final String listingId;

  @override
  EditListingActionState build() => const EditListingActionState();

  void clearFeedback() {
    if (!ref.mounted) return;
    state = state.copyWith(
      clearMessage: true,
      clearFailure: true,
      fieldErrors: const {},
    );
  }

  void _begin(String action) {
    state = state.copyWith(
      pending: {...state.pending, action},
      clearMessage: true,
      clearFailure: true,
      fieldErrors: const {},
    );
  }

  void _end(String action) {
    if (!ref.mounted) return;
    state = state.copyWith(pending: {...state.pending}..remove(action));
  }

  void _failure(AppFailure error) {
    if (!ref.mounted) return;
    final mapped = mapFailure(error);
    state = state.copyWith(
      failure: error,
      fieldErrors: mapped.fieldErrors,
      clearMessage: true,
    );
  }

  void _invalidateListing() {
    ref.invalidate(listingForEditProvider(listingId));
    ref.invalidate(myListingsCountsProvider);
    ref.invalidate(myListingsProvider);
    ref.invalidate(profileOverviewProvider);
    ref.invalidate(listingsProvider);
    ref.invalidate(featuredProvider);
  }

  Future<bool> save(Map<String, dynamic> body) async {
    if (state.isPending('save')) return false;
    _begin('save');
    try {
      final payload = await ref
          .read(myListingsRepositoryProvider)
          .update(listingId, body: body);
      if (!ref.mounted) return false;
      _invalidateListing();
      _end('save');
      state = state.copyWith(message: payload.message ?? 'Listing updated.');
      return true;
    } on AppFailure catch (error) {
      _end('save');
      _failure(error);
      return false;
    } catch (_) {
      _end('save');
      _failure(const AppFailure(FailureKind.server));
      return false;
    }
  }

  Future<bool> uploadPhoto(PickedImage image) async {
    if (state.isPending('photo')) return false;
    final uploads = ref.read(appConfigProvider).value?.uploads;
    final validation = validatePickedImage(
      image,
      maxSizeKb: uploads?.maxImageSizeKb ?? 10240,
      allowedExtensions:
          uploads?.allowedImageTypes ??
          const ['jpg', 'jpeg', 'png', 'webp', 'heic'],
    );
    if (validation != null) {
      state = state.copyWith(
        failure: AppFailure(
          FailureKind.validation,
          code: validation,
          details: {
            'image': [validation],
          },
        ),
        fieldErrors: {
          'image': [validation],
        },
        clearMessage: true,
      );
      return false;
    }
    _begin('photo');
    try {
      await ref
          .read(myListingsRepositoryProvider)
          .uploadImage(
            listingId,
            files: {'image': (name: image.name, bytes: image.bytes)},
          );
      if (!ref.mounted) return false;
      _invalidateListing();
      _end('photo');
      state = state.copyWith(message: 'Photo uploaded.');
      return true;
    } on AppFailure catch (error) {
      _end('photo');
      _failure(error);
      return false;
    } catch (_) {
      _end('photo');
      _failure(const AppFailure(FailureKind.server));
      return false;
    }
  }

  Future<bool> deletePhoto(String imageId) async {
    if (state.isPending('photo')) return false;
    _begin('photo');
    try {
      await ref
          .read(myListingsRepositoryProvider)
          .deleteImage(listingId, imageId);
      if (!ref.mounted) return false;
      _invalidateListing();
      _end('photo');
      state = state.copyWith(message: 'Photo deleted.');
      return true;
    } on AppFailure catch (error) {
      _end('photo');
      _failure(error);
      return false;
    } catch (_) {
      _end('photo');
      _failure(const AppFailure(FailureKind.server));
      return false;
    }
  }

  Future<bool> reorderPhotos(List<String> imageIds) async {
    if (state.isPending('photo')) return false;
    _begin('photo');
    try {
      await ref
          .read(myListingsRepositoryProvider)
          .reorderImages(listingId, body: {'image_ids': imageIds});
      if (!ref.mounted) return false;
      _invalidateListing();
      _end('photo');
      return true;
    } on AppFailure catch (error) {
      _end('photo');
      _failure(error);
      return false;
    } catch (_) {
      _end('photo');
      _failure(const AppFailure(FailureKind.server));
      return false;
    }
  }
}
