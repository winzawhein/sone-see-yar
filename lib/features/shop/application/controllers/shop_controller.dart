import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../core/services/session.dart';
import '../../../../core/validators/phone.dart';
import '../../../../core/validators/validators.dart';
import '../../../auth/application/controllers/current_user_controller.dart';
import '../../../auth/data/models/auth_dtos.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../locations/application/services/listing_location_cache.dart';
import '../../../profile/application/controllers/profile_controller.dart';
import '../../../profile/application/providers/profile_providers.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../domain/entities/shop.dart';
import '../../domain/repositories/shop_repository.dart';
import '../providers/shop_providers.dart';

class ShopMutationState {
  const ShopMutationState({
    this.pending = const {},
    this.message,
    this.failure,
    this.fieldErrors = const {},
    this.upgraded = false,
    this.partialSuccess = false,
    this.upgradeNotice,
  });

  final Set<String> pending;
  final String? message;
  final AppFailure? failure;
  final Map<String, List<String>> fieldErrors;
  final bool upgraded;
  final bool partialSuccess;
  final String? upgradeNotice;

  bool isPending(String action) => pending.contains(action);

  ShopMutationState copyWith({
    Set<String>? pending,
    String? message,
    bool clearMessage = false,
    AppFailure? failure,
    bool clearFailure = false,
    Map<String, List<String>>? fieldErrors,
    bool? upgraded,
    bool? partialSuccess,
    String? upgradeNotice,
    bool clearUpgradeNotice = false,
  }) => ShopMutationState(
    pending: pending ?? this.pending,
    message: clearMessage ? null : (message ?? this.message),
    failure: clearFailure ? null : (failure ?? this.failure),
    fieldErrors: fieldErrors ?? this.fieldErrors,
    upgraded: upgraded ?? this.upgraded,
    partialSuccess: partialSuccess ?? this.partialSuccess,
    upgradeNotice: clearUpgradeNotice
        ? null
        : (upgradeNotice ?? this.upgradeNotice),
  );
}

final shopMutationProvider =
    NotifierProvider.autoDispose<ShopMutationController, ShopMutationState>(
      ShopMutationController.new,
    );

class ShopMutationController extends Notifier<ShopMutationState> {
  @override
  ShopMutationState build() => const ShopMutationState();

  void clearFeedback() {
    state = state.copyWith(
      clearMessage: true,
      clearFailure: true,
      fieldErrors: const {},
      clearUpgradeNotice: true,
    );
  }

  void begin(String action) {
    state = state.copyWith(
      pending: {...state.pending, action},
      clearMessage: true,
      clearFailure: true,
      fieldErrors: const {},
      partialSuccess: false,
      clearUpgradeNotice: true,
    );
  }

  void finish(
    String action, {
    String? message,
    AppFailure? failure,
    Map<String, List<String>> fieldErrors = const {},
    bool clearFailure = false,
    bool? upgraded,
    bool? partialSuccess,
    String? upgradeNotice,
  }) {
    state = state.copyWith(
      pending: {...state.pending}..remove(action),
      message: message,
      failure: failure,
      clearFailure: clearFailure,
      fieldErrors: fieldErrors,
      upgraded: upgraded,
      partialSuccess: partialSuccess,
      upgradeNotice: upgradeNotice,
    );
  }
}

class ShopSaveOutcome {
  const ShopSaveOutcome({
    required this.success,
    this.upgraded = false,
    this.partial = false,
    this.shop,
    this.message,
    this.failure,
    this.fieldErrors = const {},
  });

  final bool success;
  final bool upgraded;
  final bool partial;
  final Shop? shop;
  final String? message;
  final AppFailure? failure;
  final Map<String, List<String>> fieldErrors;
}

final shopControllerProvider =
    AsyncNotifierProvider.autoDispose<ShopController, Shop?>(
      ShopController.new,
      retry: (_, _) => null,
    );

/// Legacy alias used by auth flow invalidations and older imports.
final shopOverviewProvider = shopControllerProvider;

class ShopController extends AsyncNotifier<Shop?> {
  @override
  Future<Shop?> build() async {
    final token = ref.watch(sessionTokenProvider);
    if (token == null) {
      throw const AppFailure(FailureKind.unauthorized, status: 401);
    }
    final shop = await ref.watch(shopRepositoryProvider).fetchShop();
    if (ref.mounted) {
      unawaited(
        ref
            .read(listingLocationCacheProvider)
            .write(token, listingLocationPrefillFromShop(shop)),
      );
    }
    return shop;
  }

  Future<void> refresh() async {
    final result = await AsyncValue.guard(
      () => ref.read(shopRepositoryProvider).fetchShop(),
    );
    if (!ref.mounted) return;
    state = result;
  }

  Future<ShopSaveOutcome> saveShop(
    ShopInput input, {
    bool upgrade = false,
  }) async {
    final mutation = ref.read(shopMutationProvider.notifier);
    if (mutation.state.isPending('save')) {
      return const ShopSaveOutcome(success: false);
    }
    mutation.begin('save');
    final shopRepo = ref.read(shopRepositoryProvider);
    var didUpgrade = false;
    if (upgrade) {
      try {
        final payload = await ref
            .read(profileRepositoryProvider)
            .update(
              body: upgradeShopPayload(
                name: input.name,
                address: input.address ?? '',
                township: input.township,
              ),
            );
        final user = AuthDtos.currentUser(payload.data);
        if (!ref.mounted) {
          return const ShopSaveOutcome(success: false);
        }
        didUpgrade = true;
        ref.read(currentUserProvider.notifier).updateUser(user);
        ref.invalidate(profileOverviewProvider);
      } on AppFailure catch (error) {
        if (!ref.mounted) {
          return ShopSaveOutcome(success: false, failure: error);
        }
        final mapped = mapFailure(error);
        mutation.finish(
          'save',
          failure: error,
          fieldErrors: mapped.fieldErrors,
        );
        return ShopSaveOutcome(
          success: false,
          failure: error,
          fieldErrors: mapped.fieldErrors,
          message: mapped.formMessage,
        );
      } catch (_) {
        if (!ref.mounted) {
          return const ShopSaveOutcome(
            success: false,
            failure: AppFailure(FailureKind.server),
          );
        }
        const failure = AppFailure(FailureKind.server);
        mutation.finish('save', failure: failure);
        return const ShopSaveOutcome(success: false, failure: failure);
      }
    }
    try {
      final result = await shopRepo.saveShop(input);
      if (!ref.mounted) {
        return ShopSaveOutcome(
          success: true,
          upgraded: didUpgrade,
          shop: result.shop,
          message: result.message,
        );
      }
      state = AsyncData(result.shop);
      unawaited(
        ref
            .read(listingLocationCacheProvider)
            .write(
              ref.read(sessionTokenProvider),
              listingLocationPrefillFromShop(result.shop),
            ),
      );
      ref.invalidate(profileOverviewProvider);
      mutation.finish(
        'save',
        message: result.message ?? 'Shop saved.',
        clearFailure: true,
        upgraded: didUpgrade,
        partialSuccess: false,
      );
      return ShopSaveOutcome(
        success: true,
        upgraded: didUpgrade,
        shop: result.shop,
        message: result.message ?? 'Shop saved.',
      );
    } on AppFailure catch (error) {
      if (!ref.mounted) return ShopSaveOutcome(success: false, failure: error);
      final mapped = mapFailure(error);
      if (didUpgrade) {
        Shop? currentShop;
        try {
          currentShop = await ref.read(shopRepositoryProvider).fetchShop();
        } catch (_) {
          currentShop = null;
        }
        if (!ref.mounted) {
          return ShopSaveOutcome(
            success: false,
            upgraded: true,
            partial: true,
            failure: error,
          );
        }
        if (currentShop != null) state = AsyncData(currentShop);
        const notice =
            'Business upgrade completed, but some shop details could not be saved. Save again.';
        ref.invalidate(profileOverviewProvider);
        mutation.finish(
          'save',
          failure: error,
          fieldErrors: mapped.fieldErrors,
          message: mapped.formMessage,
          upgraded: true,
          partialSuccess: true,
          upgradeNotice: notice,
        );
        return ShopSaveOutcome(
          success: false,
          upgraded: true,
          partial: true,
          shop: currentShop,
          failure: error,
          fieldErrors: mapped.fieldErrors,
          message: mapped.formMessage,
        );
      }
      mutation.finish('save', failure: error, fieldErrors: mapped.fieldErrors);
      return ShopSaveOutcome(
        success: false,
        failure: error,
        fieldErrors: mapped.fieldErrors,
        message: mapped.formMessage,
      );
    } catch (_) {
      if (!ref.mounted) {
        return const ShopSaveOutcome(
          success: false,
          failure: AppFailure(FailureKind.server),
        );
      }
      if (didUpgrade) {
        Shop? currentShop;
        try {
          currentShop = await ref.read(shopRepositoryProvider).fetchShop();
        } catch (_) {
          currentShop = null;
        }
        if (!ref.mounted) {
          return const ShopSaveOutcome(
            success: false,
            upgraded: true,
            partial: true,
            failure: AppFailure(FailureKind.server),
          );
        }
        if (currentShop != null) state = AsyncData(currentShop);
        const notice =
            'Business upgrade completed, but some shop details could not be saved. Save again.';
        mutation.finish(
          'save',
          failure: const AppFailure(FailureKind.server),
          upgraded: true,
          partialSuccess: true,
          upgradeNotice: notice,
        );
        return ShopSaveOutcome(
          success: false,
          upgraded: true,
          partial: true,
          shop: currentShop,
          message: notice,
        );
      }
      const failure = AppFailure(FailureKind.server);
      mutation.finish('save', failure: failure);
      return const ShopSaveOutcome(success: false, failure: failure);
    }
  }

  Future<bool> uploadLogo(PickedImage image) =>
      _uploadImage(image, 'logo', cover: false);

  Future<bool> uploadCover(PickedImage image) =>
      _uploadImage(image, 'cover', cover: true);

  Future<bool> _uploadImage(
    PickedImage image,
    String action, {
    required bool cover,
  }) async {
    final mutation = ref.read(shopMutationProvider.notifier);
    if (mutation.state.isPending(action)) return false;
    if (state.value == null) {
      const failure = AppFailure(
        FailureKind.notFound,
        status: 404,
        code: 'NOT_FOUND',
        message: 'Create your shop first.',
      );
      mutation.finish(
        action,
        failure: failure,
        message: 'Create your shop first.',
      );
      return false;
    }
    final uploads = ref.read(appConfigProvider).value?.uploads;
    final validation = validatePickedImage(
      image,
      maxSizeKb: uploads?.maxImageSizeKb ?? 10240,
      allowedExtensions:
          uploads?.allowedImageTypes ??
          const ['jpg', 'jpeg', 'png', 'webp', 'heic'],
    );
    if (validation != null) {
      final failure = AppFailure(
        FailureKind.validation,
        code: 'VALIDATION_ERROR',
        details: {
          'image': [validation],
        },
      );
      mutation.finish(
        action,
        failure: failure,
        fieldErrors: {
          'image': [validation],
        },
      );
      return false;
    }
    mutation.begin(action);
    try {
      final repo = ref.read(shopRepositoryProvider);
      final result = cover
          ? await repo.uploadShopCover(name: image.name, bytes: image.bytes)
          : await repo.uploadShopLogo(name: image.name, bytes: image.bytes);
      if (!ref.mounted) return true;
      state = AsyncData(result.shop);
      ref.invalidate(profileOverviewProvider);
      mutation.finish(
        action,
        message:
            result.message ??
            (cover ? 'Shop cover updated.' : 'Shop logo updated.'),
        clearFailure: true,
      );
      return true;
    } on AppFailure catch (error) {
      if (!ref.mounted) return false;
      final mapped = mapFailure(error);
      mutation.finish(
        action,
        failure: error,
        fieldErrors: mapped.fieldErrors,
        message: mapped.formMessage,
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      mutation.finish(action, failure: const AppFailure(FailureKind.server));
      return false;
    }
  }
}

class ShopFormState {
  const ShopFormState({
    this.name = '',
    this.slug = '',
    this.descriptionMy = '',
    this.descriptionEn = '',
    this.phones = const [''],
    this.regionId,
    this.districtId,
    this.township,
    this.address = '',
    this.openingHours = '',
    this.facebookUrl = '',
    this.fieldErrors = const {},
    this.dirty = false,
    this.seeded = false,
  });

  final String name;
  final String slug;
  final String descriptionMy;
  final String descriptionEn;
  final List<String> phones;
  final int? regionId;
  final int? districtId;
  final String? township;
  final String address;
  final String openingHours;
  final String facebookUrl;
  final Map<String, List<String>> fieldErrors;
  final bool dirty;
  final bool seeded;

  ShopFormState copyWith({
    String? name,
    String? slug,
    String? descriptionMy,
    String? descriptionEn,
    List<String>? phones,
    int? regionId,
    bool clearRegion = false,
    int? districtId,
    bool clearDistrict = false,
    String? township,
    bool clearTownship = false,
    String? address,
    String? openingHours,
    String? facebookUrl,
    Map<String, List<String>>? fieldErrors,
    bool? dirty,
    bool? seeded,
  }) => ShopFormState(
    name: name ?? this.name,
    slug: slug ?? this.slug,
    descriptionMy: descriptionMy ?? this.descriptionMy,
    descriptionEn: descriptionEn ?? this.descriptionEn,
    phones: phones ?? this.phones,
    regionId: clearRegion ? null : (regionId ?? this.regionId),
    districtId: clearDistrict ? null : (districtId ?? this.districtId),
    township: clearTownship ? null : (township ?? this.township),
    address: address ?? this.address,
    openingHours: openingHours ?? this.openingHours,
    facebookUrl: facebookUrl ?? this.facebookUrl,
    fieldErrors: fieldErrors ?? this.fieldErrors,
    dirty: dirty ?? this.dirty,
    seeded: seeded ?? this.seeded,
  );
}

final shopFormProvider =
    NotifierProvider.autoDispose<ShopFormController, ShopFormState>(
      ShopFormController.new,
    );

class ShopFormController extends Notifier<ShopFormState> {
  @override
  ShopFormState build() => const ShopFormState();

  void seedFromShop(Shop? shop, {required bool upgrade}) {
    if (shop == null) {
      state = ShopFormState(
        seeded: true,
        phones: upgrade ? const [''] : const [''],
      );
      return;
    }
    final translations = shop.descriptionTranslations;
    final my = translations?['my'] ?? shop.description;
    final en = translations?['en'] ?? shop.description;
    state = ShopFormState(
      name: shop.name,
      slug: shop.slug,
      descriptionMy: my ?? '',
      descriptionEn: en ?? '',
      phones: shop.phones.isEmpty ? const [''] : shop.phones,
      regionId: shop.location?.regionId,
      districtId: shop.location?.districtId,
      township: shop.location?.townshipSlug,
      address: shop.address ?? '',
      openingHours: shop.openingHours ?? '',
      facebookUrl: shop.facebookUrl ?? '',
      seeded: true,
    );
  }

  void seedForUpgrade(CurrentUser user) {
    state = ShopFormState(phones: [user.phone ?? ''], seeded: true);
  }

  void setName(String value) =>
      state = state.copyWith(name: value, dirty: true);
  void setSlug(String value) =>
      state = state.copyWith(slug: value.toLowerCase(), dirty: true);
  void setDescriptionMy(String value) =>
      state = state.copyWith(descriptionMy: value, dirty: true);
  void setDescriptionEn(String value) =>
      state = state.copyWith(descriptionEn: value, dirty: true);
  void setAddress(String value) =>
      state = state.copyWith(address: value, dirty: true);
  void setOpeningHours(String value) =>
      state = state.copyWith(openingHours: value, dirty: true);
  void setFacebookUrl(String value) =>
      state = state.copyWith(facebookUrl: value, dirty: true);

  void setPhone(int index, String value) {
    if (index < 0 || index >= state.phones.length) return;
    final next = [...state.phones];
    next[index] = value;
    state = state.copyWith(phones: next, dirty: true);
  }

  void addPhone() {
    if (state.phones.length >= 3) return;
    state = state.copyWith(phones: [...state.phones, ''], dirty: true);
  }

  void removePhone(int index) {
    if (state.phones.length <= 1) {
      state = state.copyWith(phones: const [''], dirty: true);
      return;
    }
    final next = [...state.phones]..removeAt(index);
    state = state.copyWith(phones: next, dirty: true);
  }

  void setRegion(int? value) {
    state = state.copyWith(
      regionId: value,
      clearRegion: value == null,
      clearDistrict: true,
      clearTownship: true,
      dirty: true,
    );
  }

  void setDistrict(int? value) {
    state = state.copyWith(
      districtId: value,
      clearDistrict: value == null,
      clearTownship: true,
      dirty: true,
    );
  }

  void setTownship(String? value) {
    state = state.copyWith(
      township: value,
      clearTownship: value == null || value.isEmpty,
      dirty: true,
    );
  }

  Map<String, List<String>> validate({required bool upgrade}) {
    final errors = <String, List<String>>{};
    final nameError = validateShopName(state.name);
    if (nameError != null) errors['name'] = [nameError];
    final slugError = validateShopSlug(state.slug);
    if (slugError != null) errors['slug'] = [slugError];
    final descMyError = validateShopDescription(state.descriptionMy);
    if (descMyError != null) errors['description.my'] = [descMyError];
    final descEnError = validateShopDescription(state.descriptionEn);
    if (descEnError != null) errors['description.en'] = [descEnError];
    if (state.phones.length > 3) {
      errors['phones'] = ['phones_max'];
    } else {
      for (var i = 0; i < state.phones.length; i++) {
        final value = state.phones[i].trim();
        if (value.isEmpty) continue;
        if (normalizeMyanmarPhone(value) == null) {
          errors['phones.$i'] = ['phone'];
        }
      }
    }
    final addressError = validateShopAddress(state.address);
    if (addressError != null) {
      errors['address'] = [addressError];
    } else if (upgrade && state.address.trim().isEmpty) {
      errors['address'] = ['address_required'];
    }
    final hoursError = validateOpeningHours(state.openingHours);
    if (hoursError != null) errors['opening_hours'] = [hoursError];
    final facebookError = validateFacebookUrl(state.facebookUrl);
    if (facebookError != null) errors['facebook_url'] = [facebookError];
    state = state.copyWith(fieldErrors: errors);
    return errors;
  }

  void setFieldErrors(Map<String, List<String>> errors) {
    final normalized = <String, List<String>>{};
    for (final entry in errors.entries) {
      var key = entry.key;
      if (key.startsWith('shop.')) key = key.substring(5);
      normalized[key] = entry.value;
    }
    state = state.copyWith(fieldErrors: normalized);
  }

  ShopInput toInput() {
    final normalizedPhones = <String>[];
    for (final value in state.phones) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) continue;
      final normalized = normalizeMyanmarPhone(trimmed) ?? trimmed;
      if (!normalizedPhones.contains(normalized)) {
        normalizedPhones.add(normalized);
      }
    }
    final slugValue = state.slug.trim();
    final addressValue = state.address.trim();
    final hoursValue = state.openingHours.trim();
    final facebookValue = state.facebookUrl.trim();
    return ShopInput(
      name: state.name.trim(),
      slug: slugValue.isEmpty ? null : slugValue,
      descriptionMy: state.descriptionMy.trim(),
      descriptionEn: state.descriptionEn.trim(),
      phones: normalizedPhones,
      township: state.township,
      address: addressValue.isEmpty ? null : addressValue,
      openingHours: hoursValue.isEmpty ? null : hoursValue,
      facebookUrl: facebookValue.isEmpty ? null : facebookValue,
    );
  }

  void markSaved() {
    state = state.copyWith(dirty: false, fieldErrors: const {});
  }
}
