import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../core/services/session.dart';
import '../../../../core/validators/validators.dart';
import '../../../../shared/providers/language.dart';
import '../../../../shared/providers/theme.dart';
import '../../../auth/application/controllers/auth_controller.dart';
import '../../../auth/application/controllers/current_user_controller.dart';
import '../../../auth/application/providers/auth_providers.dart';
import '../../../auth/application/services/auth_session_service.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../dashboard/application/controllers/dashboard_controller.dart';
import '../../../featured/application/providers/featured_providers.dart';
import '../../../featured/domain/repositories/featured_repository.dart';
import '../../../locations/application/services/listing_location_cache.dart';
import '../../../notifications/application/controllers/alerts_inbox_controller.dart';
import '../../../notifications/application/controllers/notifications_controller.dart';
import '../../../pages/application/controllers/pages_controller.dart';
import '../../../settings/application/controllers/alert_settings_controller.dart';
import '../../../settings/application/controllers/settings_controller.dart';
import '../../../shop/application/controllers/shop_controller.dart';
import '../../../shop/application/providers/shop_providers.dart';
import '../../../shop/domain/entities/shop.dart';
import '../../../shop/domain/repositories/shop_repository.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../domain/entities/profile_overview.dart';
import '../../domain/repositories/profile_repository.dart';
import '../providers/profile_providers.dart';

final profileOverviewProvider =
    AsyncNotifierProvider.autoDispose<
      ProfileOverviewController,
      ProfileOverview
    >(ProfileOverviewController.new, retry: (_, _) => null);

class ProfileOverviewController extends AsyncNotifier<ProfileOverview> {
  @override
  Future<ProfileOverview> build() async {
    final token = ref.watch(sessionTokenProvider);
    if (token == null) {
      throw const AppFailure(FailureKind.unauthorized, status: 401);
    }
    return _load();
  }

  Future<ProfileOverview> _load() async {
    final repository = ref.read(profileRepositoryProvider);
    final user = await repository.fetchCurrentUser();
    if (ref.mounted) {
      ref.read(currentUserProvider.notifier).updateUser(user);
    }
    final shopRepository = ref.read(shopRepositoryProvider);
    final featuredRepository = ref.read(featuredRepositoryProvider);
    Future<Shop?> loadShop() async {
      if (!user.isBusiness) return null;
      try {
        return await shopRepository.fetchShop();
      } catch (_) {
        return null;
      }
    }

    Future<int?> loadOffer() async {
      try {
        return (await featuredRepository.fetchOffer()).pointsBalance;
      } catch (_) {
        return null;
      }
    }

    final results = await Future.wait<Object?>([loadShop(), loadOffer()]);
    return ProfileOverview(
      user: user,
      shop: results[0] as Shop?,
      pointsBalance: results[1] as int?,
    );
  }

  Future<void> refresh() async {
    try {
      final data = await _load();
      if (ref.mounted) state = AsyncData(data);
    } catch (error, stackTrace) {
      if (ref.mounted && state.value == null) {
        state = AsyncError(error, stackTrace);
      }
    }
  }

  void applyPointsBalance(int balance) {
    final current = state.value;
    if (current != null) {
      state = AsyncData(current.copyWith(pointsBalance: balance));
    }
  }

  void applyUser(CurrentUser user) {
    final current = state.value;
    if (current != null) {
      state = AsyncData(current.copyWith(user: user));
    }
  }
}

class ProfileActionState {
  const ProfileActionState({
    this.pending = const {},
    this.message,
    this.failure,
    this.fieldErrors = const {},
    this.avatarPreview,
  });

  final Set<String> pending;
  final String? message;
  final AppFailure? failure;
  final Map<String, List<String>> fieldErrors;
  final Uint8List? avatarPreview;

  bool isPending(String action) => pending.contains(action);
  bool get isBusy => pending.isNotEmpty;

  ProfileActionState copyWith({
    Set<String>? pending,
    String? message,
    bool clearMessage = false,
    AppFailure? failure,
    bool clearFailure = false,
    Map<String, List<String>>? fieldErrors,
    Uint8List? avatarPreview,
    bool clearAvatarPreview = false,
  }) => ProfileActionState(
    pending: pending ?? this.pending,
    message: clearMessage ? null : (message ?? this.message),
    failure: clearFailure ? null : (failure ?? this.failure),
    fieldErrors: fieldErrors ?? this.fieldErrors,
    avatarPreview: clearAvatarPreview
        ? null
        : (avatarPreview ?? this.avatarPreview),
  );
}

final profileControllerProvider =
    NotifierProvider.autoDispose<ProfileController, ProfileActionState>(
      ProfileController.new,
    );

class ProfileController extends Notifier<ProfileActionState> {
  @override
  ProfileActionState build() => const ProfileActionState();

  void clearFeedback() {
    state = state.copyWith(
      clearMessage: true,
      clearFailure: true,
      fieldErrors: const {},
    );
  }

  void setNotice(String message) {
    state = state.copyWith(
      message: message,
      clearFailure: true,
      fieldErrors: const {},
    );
  }

  void _begin(String action, {Uint8List? avatarPreview}) {
    state = state.copyWith(
      pending: {...state.pending, action},
      clearMessage: true,
      clearFailure: true,
      fieldErrors: const {},
      avatarPreview: avatarPreview,
      clearAvatarPreview: avatarPreview == null,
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
      clearAvatarPreview: true,
    );
  }

  Future<bool> updateProfile(ProfileUpdateInput input) async {
    if (input.isEmpty) return true;
    if (state.isPending('update')) return false;
    _begin('update');
    try {
      final result = await ref
          .read(profileRepositoryProvider)
          .updateProfile(input);
      if (!ref.mounted) return false;
      ref.read(currentUserProvider.notifier).updateUser(result.data);
      ref.invalidate(profileOverviewProvider);
      if (input.locale != null) {
        await ref.read(languageProvider.notifier).setLocale(input.locale!);
        invalidateLocalizedData(ref);
      }
      _end('update');
      state = state.copyWith(
        message: result.message ?? 'Your profile has been updated.',
      );
      return true;
    } on AppFailure catch (error) {
      _end('update');
      _failure(error);
      return false;
    } catch (_) {
      _end('update');
      _failure(const AppFailure(FailureKind.server));
      return false;
    }
  }

  Future<bool> saveListingPreferences(ListingPreferences preferences) async {
    if (state.isPending('listing_preferences')) return false;
    _begin('listing_preferences');
    try {
      final cache = ref.read(listingLocationCacheProvider);
      final token = ref.read(sessionTokenProvider);
      await cache.writePreferences(token, preferences);
      if (!ref.mounted) return true;
      ref.invalidate(savedListingPreferencesProvider);
      _end('listing_preferences');
      state = state.copyWith(message: 'Listing preferences saved.');
      return true;
    } catch (_) {
      _end('listing_preferences');
      _failure(const AppFailure(FailureKind.server));
      return false;
    }
  }

  Future<bool> uploadAvatar(PickedImage image) async {
    if (state.isPending('avatar')) return false;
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
    _begin('avatar', avatarPreview: image.bytes);
    try {
      final result = await ref
          .read(profileRepositoryProvider)
          .uploadAvatarImage(image);
      if (!ref.mounted) return false;
      ref.read(currentUserProvider.notifier).updateUser(result.data);
      ref.invalidate(profileOverviewProvider);
      _end('avatar');
      state = state.copyWith(
        clearAvatarPreview: true,
        message: result.message ?? 'Profile photo updated.',
      );
      return true;
    } on AppFailure catch (error) {
      _end('avatar');
      _failure(error);
      return false;
    } catch (_) {
      _end('avatar');
      _failure(const AppFailure(FailureKind.server));
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmation,
  }) async {
    if (state.isPending('password')) return false;
    final localError = validatePasswordChange(
      currentPassword: currentPassword,
      newPassword: newPassword,
      confirmation: confirmation,
    );
    final errors = <String, List<String>>{
      if (currentPassword.isEmpty)
        'current_password': ['current_password_required'],
      if (localError != null && localError != 'password_same')
        'password': [localError],
      if (localError == 'password_same') 'password': ['password_same'],
    };
    if (errors.isNotEmpty) {
      final failure = AppFailure(
        FailureKind.validation,
        code: 'VALIDATION_ERROR',
        details: errors,
      );
      state = state.copyWith(
        failure: failure,
        fieldErrors: errors,
        clearMessage: true,
      );
      return false;
    }
    _begin('password');
    try {
      final result = await ref
          .read(profileRepositoryProvider)
          .changePasswordFields(
            currentPassword: currentPassword,
            newPassword: newPassword,
            confirmation: confirmation,
          );
      if (!ref.mounted) return false;
      _end('password');
      state = state.copyWith(
        message: result.message ?? 'Your password has been changed.',
      );
      return true;
    } on AppFailure catch (error) {
      _end('password');
      _failure(error);
      return false;
    } catch (_) {
      _end('password');
      _failure(const AppFailure(FailureKind.server));
      return false;
    }
  }

  Future<bool> updateLocale(String locale) async {
    if (state.isPending('locale')) return false;
    if (locale == 'zh') {
      await ref.read(languageProvider.notifier).setLocale(locale);
      if (ref.mounted) invalidateLocalizedData(ref);
      return true;
    }
    final previous = ref.read(languageProvider);
    _begin('locale');
    await ref.read(languageProvider.notifier).setLocale(locale);
    try {
      final result = await ref
          .read(profileRepositoryProvider)
          .updateProfile(ProfileUpdateInput(locale: locale));
      if (!ref.mounted) return false;
      ref.read(currentUserProvider.notifier).updateUser(result.data);
      invalidateLocalizedData(ref);
      ref.invalidate(profileOverviewProvider);
      _end('locale');
      state = state.copyWith(message: result.message);
      return true;
    } on AppFailure catch (error) {
      if (ref.mounted) {
        await ref.read(languageProvider.notifier).setLocale(previous);
      }
      _end('locale');
      _failure(error);
      return false;
    } catch (_) {
      if (ref.mounted) {
        await ref.read(languageProvider.notifier).setLocale(previous);
      }
      _end('locale');
      _failure(const AppFailure(FailureKind.server));
      return false;
    }
  }

  Future<String?> deleteAccount(String password) async {
    if (state.isPending('delete')) return null;
    if (password.isEmpty) {
      const failure = AppFailure(
        FailureKind.validation,
        code: 'VALIDATION_ERROR',
        details: {
          'password': ['password_required'],
        },
      );
      state = state.copyWith(
        failure: failure,
        fieldErrors: const {
          'password': ['password_required'],
        },
        clearMessage: true,
      );
      return null;
    }
    _begin('delete');
    try {
      final result = await ref
          .read(profileRepositoryProvider)
          .deleteAccountWithPassword(password);
      if (!ref.mounted) return result.message;
      _end('delete');
      await ref.read(authSessionServiceProvider).clearLocal(forceLogin: false);
      ref.read(pushTokenSyncProvider).reset();
      ref.read(authRedirectProvider.notifier).clear();
      invalidateSessionData(ref);
      ref.read(currentUserProvider.notifier).clear();
      state = state.copyWith(
        message: result.message ?? 'Your account has been deleted.',
      );
      return state.message;
    } on AppFailure catch (error) {
      _end('delete');
      _failure(error);
      return null;
    } catch (_) {
      _end('delete');
      _failure(const AppFailure(FailureKind.server));
      return null;
    }
  }

  Future<void> logout({bool all = false}) async {
    if (state.isPending('logout')) return;
    _begin('logout');
    try {
      await ref.read(authControllerProvider.notifier).logout(all: all);
    } finally {
      _end('logout');
    }
  }
}

void invalidateLocalizedData(Ref ref) {
  ref.invalidate(profileOverviewProvider);
  ref.invalidate(appConfigProvider);
  ref.invalidate(shopControllerProvider);
  ref.invalidate(dashboardControllerProvider);
  ref.invalidate(listingStatsProvider);
  ref.invalidate(staticPageProvider);
  ref.invalidate(notificationsOverviewProvider);
  ref.invalidate(settingsOverviewProvider);
  ref.invalidate(alertsInboxControllerProvider);
  ref.invalidate(alertSettingsControllerProvider);
}

final deleteAccountExpandedProvider =
    NotifierProvider.autoDispose<DeleteAccountExpandedController, bool>(
      DeleteAccountExpandedController.new,
    );

class DeleteAccountExpandedController extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle() => state = !state;
  void collapse() => state = false;
}

final aboutExpandedProvider =
    NotifierProvider.autoDispose<AboutExpandedController, bool>(
      AboutExpandedController.new,
    );

class AboutExpandedController extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle() => state = !state;
}

class ProfileSettingsFormState {
  const ProfileSettingsFormState({
    this.name = '',
    this.email = '',
    this.locale = 'en',
    this.initialName = '',
    this.initialEmail = '',
    this.initialLocale = 'en',
    this.fieldErrors = const {},
    this.saving = false,
  });

  final String name;
  final String email;
  final String locale;
  final String initialName;
  final String initialEmail;
  final String initialLocale;
  final Map<String, List<String>> fieldErrors;
  final bool saving;

  bool get isDirty =>
      name.trim() != initialName.trim() ||
      email.trim() != initialEmail.trim() ||
      locale != initialLocale;

  bool get canSave => isDirty && !saving;

  ProfileUpdateInput buildInput() {
    final normalizedName = name.trim();
    final normalizedEmail = email.trim();
    final normalizedInitialEmail = initialEmail.trim();
    return ProfileUpdateInput(
      name: normalizedName != initialName.trim() ? normalizedName : null,
      clearEmail:
          normalizedEmail != normalizedInitialEmail && normalizedEmail.isEmpty,
      email:
          normalizedEmail != normalizedInitialEmail &&
              normalizedEmail.isNotEmpty
          ? normalizedEmail
          : null,
      locale: locale != initialLocale ? locale : null,
    );
  }

  ProfileSettingsFormState copyWith({
    String? name,
    String? email,
    String? locale,
    String? initialName,
    String? initialEmail,
    String? initialLocale,
    Map<String, List<String>>? fieldErrors,
    bool? saving,
    bool resetErrors = false,
  }) => ProfileSettingsFormState(
    name: name ?? this.name,
    email: email ?? this.email,
    locale: locale ?? this.locale,
    initialName: initialName ?? this.initialName,
    initialEmail: initialEmail ?? this.initialEmail,
    initialLocale: initialLocale ?? this.initialLocale,
    fieldErrors: resetErrors ? const {} : (fieldErrors ?? this.fieldErrors),
    saving: saving ?? this.saving,
  );

  static String initialNameFor(CurrentUser user) => user.name;
  static String initialEmailFor(CurrentUser user) => user.email ?? '';
  static String initialLocaleFor(CurrentUser user) =>
      user.locale == 'my' ? 'my' : 'en';
}

final profileSettingsFormProvider =
    NotifierProvider.autoDispose<
      ProfileSettingsFormController,
      ProfileSettingsFormState
    >(ProfileSettingsFormController.new);

class ProfileSettingsFormController extends Notifier<ProfileSettingsFormState> {
  @override
  ProfileSettingsFormState build() => const ProfileSettingsFormState();

  void seedFromUser(CurrentUser user, {bool force = false}) {
    if (!force && (state.isDirty || state.initialName.isNotEmpty)) return;
    state = ProfileSettingsFormState(
      name: user.name,
      email: user.email ?? '',
      locale: user.locale == 'my' ? 'my' : 'en',
      initialName: user.name,
      initialEmail: user.email ?? '',
      initialLocale: user.locale == 'my' ? 'my' : 'en',
      fieldErrors: state.fieldErrors,
      saving: state.saving,
    );
  }

  void setName(String value) {
    state = state.copyWith(name: value, resetErrors: true);
  }

  void setEmail(String value) {
    state = state.copyWith(email: value, resetErrors: true);
  }

  void setLocale(String value) {
    state = state.copyWith(locale: value == 'my' ? 'my' : 'en');
  }

  void setSaving(bool saving) {
    state = state.copyWith(saving: saving);
  }

  void setFieldErrors(Map<String, List<String>> errors) {
    state = state.copyWith(fieldErrors: errors);
  }

  void clearErrors() {
    state = state.copyWith(fieldErrors: const {});
  }

  Map<String, List<String>> validate() {
    final errors = <String, List<String>>{};
    final nameError = validateProfileName(state.name);
    if (nameError != null) errors['name'] = [nameError];
    final emailError = validateProfileEmail(state.email);
    if (emailError != null) errors['email'] = [emailError];
    state = state.copyWith(fieldErrors: errors);
    return errors;
  }

  void markSaved(
    ProfileUpdateInput input, {
    required String name,
    required String email,
    required String locale,
  }) {
    state = state.copyWith(
      initialName: name.trim(),
      initialEmail: email.trim(),
      initialLocale: locale,
      fieldErrors: const {},
      saving: false,
    );
  }
}

class ListingPreferencesFormState {
  const ListingPreferencesFormState({
    this.regionId,
    this.districtId,
    this.township,
    this.address = '',
    this.locationPrivate = false,
    this.phonePrivate = false,
    this.initialRegionId,
    this.initialDistrictId,
    this.initialTownship,
    this.initialAddress = '',
    this.initialLocationPrivate = false,
    this.initialPhonePrivate = false,
    this.fieldErrors = const {},
    this.saving = false,
  });

  final int? regionId;
  final int? districtId;
  final String? township;
  final String address;
  final bool locationPrivate;
  final bool phonePrivate;
  final int? initialRegionId;
  final int? initialDistrictId;
  final String? initialTownship;
  final String initialAddress;
  final bool initialLocationPrivate;
  final bool initialPhonePrivate;
  final Map<String, List<String>> fieldErrors;
  final bool saving;

  bool get isDirty =>
      regionId != initialRegionId ||
      districtId != initialDistrictId ||
      township != initialTownship ||
      address.trim() != initialAddress.trim() ||
      locationPrivate != initialLocationPrivate ||
      phonePrivate != initialPhonePrivate;

  bool get canSave => isDirty && !saving;

  ListingPreferences buildPreferences(ListingLocationPreference? location) =>
      ListingPreferences(
        location: location,
        address: address.trim().isEmpty ? null : address.trim(),
        locationPrivate: locationPrivate,
        phonePrivate: phonePrivate,
      );

  ListingPreferencesFormState copyWith({
    int? regionId,
    bool clearRegion = false,
    int? districtId,
    bool clearDistrict = false,
    String? township,
    bool clearTownship = false,
    String? address,
    bool? locationPrivate,
    bool? phonePrivate,
    int? initialRegionId,
    bool clearInitialRegion = false,
    int? initialDistrictId,
    bool clearInitialDistrict = false,
    String? initialTownship,
    bool clearInitialTownship = false,
    String? initialAddress,
    bool? initialLocationPrivate,
    bool? initialPhonePrivate,
    Map<String, List<String>>? fieldErrors,
    bool? saving,
  }) => ListingPreferencesFormState(
    regionId: clearRegion ? null : (regionId ?? this.regionId),
    districtId: clearDistrict ? null : (districtId ?? this.districtId),
    township: clearTownship ? null : (township ?? this.township),
    address: address ?? this.address,
    locationPrivate: locationPrivate ?? this.locationPrivate,
    phonePrivate: phonePrivate ?? this.phonePrivate,
    initialRegionId: clearInitialRegion
        ? null
        : (initialRegionId ?? this.initialRegionId),
    initialDistrictId: clearInitialDistrict
        ? null
        : (initialDistrictId ?? this.initialDistrictId),
    initialTownship: clearInitialTownship
        ? null
        : (initialTownship ?? this.initialTownship),
    initialAddress: initialAddress ?? this.initialAddress,
    initialLocationPrivate:
        initialLocationPrivate ?? this.initialLocationPrivate,
    initialPhonePrivate: initialPhonePrivate ?? this.initialPhonePrivate,
    fieldErrors: fieldErrors ?? this.fieldErrors,
    saving: saving ?? this.saving,
  );
}

final listingPreferencesFormProvider =
    NotifierProvider.autoDispose<
      ListingPreferencesFormController,
      ListingPreferencesFormState
    >(ListingPreferencesFormController.new);

class ListingPreferencesFormController
    extends Notifier<ListingPreferencesFormState> {
  @override
  ListingPreferencesFormState build() => const ListingPreferencesFormState();

  bool get _hasSavedSeed =>
      state.initialRegionId != null ||
      state.initialDistrictId != null ||
      state.initialTownship != null ||
      state.initialAddress.isNotEmpty ||
      state.initialLocationPrivate ||
      state.initialPhonePrivate;

  void seedFromPreferences(ListingPreferences? prefs, {bool force = false}) {
    if (!force && (state.isDirty || _hasSavedSeed)) return;
    final location = prefs?.location;
    final regionId = location?.regionId;
    final districtId = location?.districtId;
    final township = location?.townshipSlug;
    final address = prefs?.address ?? '';
    state = ListingPreferencesFormState(
      regionId: regionId,
      districtId: districtId,
      township: township,
      address: address,
      locationPrivate: prefs?.locationPrivate ?? false,
      phonePrivate: prefs?.phonePrivate ?? false,
      initialRegionId: regionId,
      initialDistrictId: districtId,
      initialTownship: township,
      initialAddress: address,
      initialLocationPrivate: prefs?.locationPrivate ?? false,
      initialPhonePrivate: prefs?.phonePrivate ?? false,
      fieldErrors: state.fieldErrors,
      saving: state.saving,
    );
  }

  void seedFromUser(CurrentUser user, {bool force = false}) =>
      seedFromPreferences(user.listingPreferences, force: force);

  void setRegion(int? value) {
    state = state.copyWith(
      regionId: value,
      clearRegion: value == null,
      clearDistrict: true,
      clearTownship: true,
      fieldErrors: const {},
    );
  }

  void setDistrict(int? value) {
    state = state.copyWith(
      districtId: value,
      clearDistrict: value == null,
      clearTownship: true,
      fieldErrors: const {},
    );
  }

  void setTownship(String? value) {
    state = state.copyWith(
      township: value,
      clearTownship: value == null || value.isEmpty,
      fieldErrors: const {},
    );
  }

  void setAddress(String value) =>
      state = state.copyWith(address: value, fieldErrors: const {});

  void setLocationPrivate(bool value) =>
      state = state.copyWith(locationPrivate: value);

  void setPhonePrivate(bool value) =>
      state = state.copyWith(phonePrivate: value);

  void setSaving(bool saving) => state = state.copyWith(saving: saving);

  void setFieldErrors(Map<String, List<String>> errors) =>
      state = state.copyWith(fieldErrors: errors);

  void clearErrors() => state = state.copyWith(fieldErrors: const {});

  Map<String, List<String>> validate() {
    final errors = <String, List<String>>{};
    if (state.address.trim().length > 255) {
      errors['listing_address'] = ['too_long'];
    }
    state = state.copyWith(fieldErrors: errors);
    return errors;
  }

  void markSaved() {
    state = state.copyWith(
      initialRegionId: state.regionId,
      clearInitialRegion: state.regionId == null,
      initialDistrictId: state.districtId,
      clearInitialDistrict: state.districtId == null,
      initialTownship: state.township,
      clearInitialTownship: state.township == null,
      initialAddress: state.address,
      initialLocationPrivate: state.locationPrivate,
      initialPhonePrivate: state.phonePrivate,
      fieldErrors: const {},
      saving: false,
    );
  }
}

final darkModeToggleProvider = Provider<Future<void> Function()>((ref) {
  return () => ref.read(themeModeProvider.notifier).toggle();
});
