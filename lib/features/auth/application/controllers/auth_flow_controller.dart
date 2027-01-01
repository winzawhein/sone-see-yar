import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/environment.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/validators/auth_rules.dart';
import '../../../../core/validators/phone.dart';
import '../../../../shared/providers/language.dart';
import '../../../shop/application/controllers/shop_controller.dart';
import '../../../shop/application/providers/shop_providers.dart';
import '../../data/models/auth_dtos.dart';
import '../../domain/entities/auth_flow_state.dart';
import '../../domain/entities/auth_method.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/register_input.dart';
import '../auth_copy.dart';
import '../providers/auth_providers.dart';
import 'auth_controller.dart';
import 'otp_countdown_controller.dart';
import 'session_controller.dart';

final authFlowControllerProvider =
    NotifierProvider.autoDispose<AuthFlowController, AuthFlowState>(
      AuthFlowController.new,
    );

class RegistrationOutcome {
  const RegistrationOutcome({required this.session, this.notice});
  final AuthSession session;
  final String? notice;
}

class AuthFlowController extends Notifier<AuthFlowState> {
  @override
  AuthFlowState build() {
    // Keep the countdown provider alive for the lifetime of the flow.
    ref.listen<OtpCountdownState>(otpCountdownProvider, (_, _) {});
    return const AuthFlowState();
  }

  String get _locale => ref.read(languageProvider);

  void startRegister({AuthMethod method = AuthMethod.email}) {
    ref.read(otpCountdownProvider.notifier).stop();
    state = AuthFlowState(
      mode: AuthFlowMode.register,
      method: method,
      formResetCounter: state.formResetCounter + 1,
      codeResetCounter: state.codeResetCounter + 1,
    );
  }

  void startReset({AuthMethod method = AuthMethod.email}) {
    ref.read(otpCountdownProvider.notifier).stop();
    state = AuthFlowState(
      mode: AuthFlowMode.resetPassword,
      method: method,
      formResetCounter: state.formResetCounter + 1,
      codeResetCounter: state.codeResetCounter + 1,
    );
  }

  void reset() {
    ref.read(otpCountdownProvider.notifier).stop();
    state = AuthFlowState(
      method: state.method,
      formResetCounter: state.formResetCounter + 1,
      codeResetCounter: state.codeResetCounter + 1,
    );
  }

  void setMethod(AuthMethod method) {
    if (state.method == method) return;
    if (state.mode != null) {
      final atFirstStep =
          (state.isRegister && state.registerStep == RegisterStep.identifier) ||
          (state.isReset && state.resetStep == ResetStep.identifier);
      if (!atFirstStep) return;
    }
    ref.read(otpCountdownProvider.notifier).stop();
    state = state.copyWith(
      method: method,
      clearNormalizedPhone: true,
      clearNormalizedEmail: true,
      clearRegistrationToken: true,
      clearResetToken: true,
      clearResendAvailableAt: true,
      clearCodeExpiresAt: true,
      clearTokenExpiresAt: true,
      submitting: false,
      resending: false,
      otpBlocked: false,
      dailyLimitReached: false,
      clearFailure: true,
      fieldErrors: const {},
      clearNotice: true,
      clearAttemptsRemaining: true,
      codeResetCounter: state.codeResetCounter + 1,
      formResetCounter: state.formResetCounter + 1,
    );
  }

  void setPhoneInput(String value) {
    state = state.copyWith(
      phoneInput: value,
      clearFailure: true,
      fieldErrors: const {},
      clearNotice: true,
      dailyLimitReached: false,
    );
  }

  void setEmailInput(String value) {
    state = state.copyWith(
      emailInput: value,
      clearFailure: true,
      fieldErrors: const {},
      clearNotice: true,
      dailyLimitReached: false,
    );
  }

  void setAccountType(String accountType) {
    state = state.copyWith(
      draft: state.draft.copyWith(accountType: accountType),
    );
  }

  void setDraftName(String value) {
    state = state.copyWith(draft: state.draft.copyWith(name: value));
  }

  void setRegion(int? regionId) {
    state = state.copyWith(
      draft: state.draft.copyWith(
        regionId: regionId,
        clearRegion: regionId == null,
        clearDistrict: true,
        clearTownship: true,
      ),
    );
  }

  void setDistrict(int? districtId) {
    state = state.copyWith(
      draft: state.draft.copyWith(
        districtId: districtId,
        clearDistrict: districtId == null,
        clearTownship: true,
      ),
    );
  }

  void setTownship(String? township) {
    state = state.copyWith(
      draft: state.draft.copyWith(
        township: township,
        clearTownship: township == null,
      ),
    );
  }

  void setAddress(String value) {
    state = state.copyWith(draft: state.draft.copyWith(address: value));
  }

  void setOpeningHours(String value) {
    state = state.copyWith(draft: state.draft.copyWith(openingHours: value));
  }

  void setDescription(String value) {
    state = state.copyWith(draft: state.draft.copyWith(description: value));
  }

  Future<void> sendOtp({
    String? phoneInput,
    String? emailInput,
    AuthMethod? method,
  }) async {
    if (state.submitting) return;
    final locale = _locale;
    final targetMethod =
        method ??
        (emailInput != null
            ? AuthMethod.email
            : phoneInput != null
            ? AuthMethod.phone
            : state.method);
    final input = targetMethod == AuthMethod.email
        ? (emailInput ?? state.emailInput)
        : (phoneInput ?? state.phoneInput);
    String? normalized;
    String? fieldErrorKey;
    String? fieldErrorMessage;
    if (targetMethod == AuthMethod.email) {
      final validation = validateEmail(input);
      if (validation != null) {
        fieldErrorKey = 'email';
        fieldErrorMessage = authText(locale, validation);
      } else {
        normalized = input.trim().toLowerCase();
      }
    } else {
      normalized = normalizeMyanmarPhone(input);
      if (normalized == null) {
        fieldErrorKey = 'phone';
        fieldErrorMessage = authText(locale, 'phone_invalid');
      }
    }
    if (normalized == null) {
      final failure = AppFailure(
        FailureKind.validation,
        code: 'VALIDATION_ERROR',
        details: {
          fieldErrorKey!: [fieldErrorMessage!],
        },
      );
      state = state.copyWith(
        method: targetMethod,
        phoneInput: targetMethod == AuthMethod.phone ? input : state.phoneInput,
        emailInput: targetMethod == AuthMethod.email ? input : state.emailInput,
        submitting: false,
        failure: failure,
        fieldErrors: {
          fieldErrorKey: [fieldErrorMessage],
        },
        clearNotice: true,
        clearAttemptsRemaining: true,
      );
      return;
    }
    final mode = state.mode ?? AuthFlowMode.register;
    state = state.copyWith(
      mode: mode,
      method: targetMethod,
      phoneInput: targetMethod == AuthMethod.phone ? input : state.phoneInput,
      emailInput: targetMethod == AuthMethod.email ? input : state.emailInput,
      normalizedPhone: targetMethod == AuthMethod.phone ? normalized : null,
      clearNormalizedPhone: targetMethod != AuthMethod.phone,
      normalizedEmail: targetMethod == AuthMethod.email ? normalized : null,
      clearNormalizedEmail: targetMethod != AuthMethod.email,
      submitting: true,
      clearFailure: true,
      fieldErrors: const {},
      clearNotice: true,
      clearAttemptsRemaining: true,
      otpBlocked: false,
      dailyLimitReached: false,
      clearRegistrationToken: true,
      clearResetToken: true,
      clearTokenExpiresAt: true,
    );
    try {
      final repository = ref.read(authRepositoryProvider);
      final challenge = switch ((mode, targetMethod)) {
        (AuthFlowMode.resetPassword, AuthMethod.email) =>
          await repository.sendEmailResetCode(normalized),
        (AuthFlowMode.resetPassword, AuthMethod.phone) =>
          await repository.sendResetOtp(normalized),
        (AuthFlowMode.register, AuthMethod.email) =>
          await repository.sendEmailRegistrationCode(normalized),
        (AuthFlowMode.register, AuthMethod.phone) =>
          await repository.sendRegistrationOtp(normalized),
      };
      if (!ref.mounted) return;
      final now = DateTime.now();
      final normalizedEmail = targetMethod == AuthMethod.email
          ? (challenge.email?.isEmpty == false ? challenge.email : normalized)
          : state.normalizedEmail;
      final normalizedPhone = targetMethod == AuthMethod.phone
          ? (challenge.phone?.isEmpty == false ? challenge.phone : normalized)
          : state.normalizedPhone;
      state = state.copyWith(
        normalizedPhone: normalizedPhone,
        clearNormalizedPhone: normalizedPhone == null,
        normalizedEmail: normalizedEmail,
        clearNormalizedEmail: normalizedEmail == null,
        submitting: false,
        resendAvailableAt: now.add(Duration(seconds: challenge.resendAfter)),
        codeExpiresAt: now.add(Duration(seconds: challenge.expiresIn)),
        registerStep: mode == AuthFlowMode.register
            ? RegisterStep.otp
            : state.registerStep,
        resetStep: mode == AuthFlowMode.resetPassword
            ? ResetStep.otp
            : state.resetStep,
        codeResetCounter: state.codeResetCounter + 1,
      );
      ref
          .read(otpCountdownProvider.notifier)
          .start(
            resendAfter: challenge.resendAfter,
            expiresIn: challenge.expiresIn,
          );
    } on AppFailure catch (error) {
      if (!ref.mounted) return;
      _applyOtpSendFailure(error);
    } catch (_) {
      if (!ref.mounted) return;
      _applyOtpSendFailure(
        AppFailure(FailureKind.server, message: authText(locale, 'server')),
      );
    }
  }

  Future<void> resendOtp() async {
    if (state.submitting || state.resending) return;
    if (state.dailyLimitReached) return;
    final countdown = ref.read(otpCountdownProvider);
    if (!countdown.canResend) return;
    final normalized = state.normalizedIdentifier;
    if (normalized == null) return;
    final mode = state.mode ?? AuthFlowMode.register;
    final method = state.method;
    state = state.copyWith(
      resending: true,
      clearFailure: true,
      fieldErrors: const {},
      clearNotice: true,
    );
    try {
      final repository = ref.read(authRepositoryProvider);
      final challenge = switch ((mode, method)) {
        (AuthFlowMode.resetPassword, AuthMethod.email) =>
          await repository.sendEmailResetCode(normalized),
        (AuthFlowMode.resetPassword, AuthMethod.phone) =>
          await repository.sendResetOtp(normalized),
        (AuthFlowMode.register, AuthMethod.email) =>
          await repository.sendEmailRegistrationCode(normalized),
        (AuthFlowMode.register, AuthMethod.phone) =>
          await repository.sendRegistrationOtp(normalized),
      };
      if (!ref.mounted) return;
      final now = DateTime.now();
      state = state.copyWith(
        resending: false,
        submitting: false,
        otpBlocked: false,
        dailyLimitReached: false,
        resendAvailableAt: now.add(Duration(seconds: challenge.resendAfter)),
        codeExpiresAt: now.add(Duration(seconds: challenge.expiresIn)),
        notice: authText(_locale, 'otp_sent'),
        codeResetCounter: state.codeResetCounter + 1,
        clearAttemptsRemaining: true,
      );
      ref
          .read(otpCountdownProvider.notifier)
          .start(
            resendAfter: challenge.resendAfter,
            expiresIn: challenge.expiresIn,
          );
    } on AppFailure catch (error) {
      if (!ref.mounted) return;
      _applyOtpSendFailure(error);
    } catch (_) {
      if (!ref.mounted) return;
      _applyOtpSendFailure(
        AppFailure(FailureKind.server, message: authText(_locale, 'server')),
      );
    }
  }

  void _applyOtpSendFailure(AppFailure error) {
    final locale = _locale;
    final mapped = mapFailure(error);
    final fieldErrors = Map<String, List<String>>.from(mapped.fieldErrors);
    final code = error.code;
    if (code == 'PHONE_ALREADY_REGISTERED' &&
        !fieldErrors.containsKey('phone')) {
      fieldErrors['phone'] = [
        mapped.formMessage ?? authText(locale, 'phone_invalid'),
      ];
    }
    if (code == 'EMAIL_ALREADY_REGISTERED' &&
        !fieldErrors.containsKey('email')) {
      fieldErrors['email'] = [
        mapped.formMessage ?? authText(locale, 'email_already_registered'),
      ];
    }
    var dailyLimitReached = state.dailyLimitReached;
    if (code == 'OTP_DAILY_LIMIT') dailyLimitReached = true;
    if (code == 'OTP_COOLDOWN' || code == 'RATE_LIMITED') {
      final retryAfter = mapped.retryAfterSeconds;
      if (retryAfter != null && retryAfter > 0) {
        state = state.copyWith(
          resendAvailableAt: DateTime.now().add(Duration(seconds: retryAfter)),
        );
        ref.read(otpCountdownProvider.notifier).startResendOnly(retryAfter);
      }
    }
    state = state.copyWith(
      submitting: false,
      resending: false,
      failure: error,
      fieldErrors: fieldErrors,
      dailyLimitReached: dailyLimitReached,
      clearNotice: true,
    );
  }

  Future<void> verifyOtp(String code) async {
    if (state.submitting ||
        state.otpBlocked ||
        !ref.read(otpCountdownProvider).canVerify) {
      return;
    }
    final locale = _locale;
    final identifier = state.normalizedIdentifier;
    if (identifier == null) {
      state = state.copyWith(
        failure: AppFailure(
          FailureKind.validation,
          code: 'TOKEN_INVALID',
          details: const {},
          message: authText(locale, 'token_invalid'),
        ),
      );
      return;
    }
    final formatError = validateOtpCode(code.trim());
    if (formatError != null) {
      final message = authText(locale, formatError);
      final failure = AppFailure(
        FailureKind.validation,
        code: 'VALIDATION_ERROR',
        details: {
          'code': [message],
        },
      );
      state = state.copyWith(
        failure: failure,
        fieldErrors: {
          'code': [message],
        },
      );
      return;
    }
    final mode = state.mode ?? AuthFlowMode.register;
    final method = state.method;
    state = state.copyWith(
      mode: mode,
      submitting: true,
      clearFailure: true,
      fieldErrors: const {},
      clearNotice: true,
    );
    try {
      final repository = ref.read(authRepositoryProvider);
      final token = switch ((mode, method)) {
        (AuthFlowMode.resetPassword, AuthMethod.email) =>
          await repository.verifyEmailResetCode(
            email: identifier,
            code: code.trim(),
          ),
        (AuthFlowMode.resetPassword, AuthMethod.phone) =>
          await repository.verifyResetOtp(phone: identifier, code: code.trim()),
        (AuthFlowMode.register, AuthMethod.email) =>
          await repository.verifyEmailRegistrationCode(
            email: identifier,
            code: code.trim(),
          ),
        (AuthFlowMode.register, AuthMethod.phone) =>
          await repository.verifyRegistrationOtp(
            phone: identifier,
            code: code.trim(),
          ),
      };
      if (!ref.mounted) return;
      final now = DateTime.now();
      final expiresAt = now.add(Duration(seconds: token.expiresIn));
      if (mode == AuthFlowMode.register) {
        state = state.copyWith(
          submitting: false,
          registrationToken: token.token,
          tokenExpiresAt: expiresAt,
          registerStep: RegisterStep.details,
          codeResetCounter: state.codeResetCounter + 1,
          clearAttemptsRemaining: true,
          clearFailure: true,
          fieldErrors: const {},
        );
      } else {
        state = state.copyWith(
          submitting: false,
          resetToken: token.token,
          tokenExpiresAt: expiresAt,
          resetStep: ResetStep.newPassword,
          codeResetCounter: state.codeResetCounter + 1,
          clearAttemptsRemaining: true,
          clearFailure: true,
          fieldErrors: const {},
        );
      }
      ref.read(otpCountdownProvider.notifier).startTokenExpiry(token.expiresIn);
    } on AppFailure catch (error) {
      if (!ref.mounted) return;
      _applyOtpVerifyFailure(error);
    } catch (_) {
      if (!ref.mounted) return;
      _applyOtpVerifyFailure(
        AppFailure(FailureKind.server, message: authText(locale, 'server')),
      );
    }
  }

  void _applyOtpVerifyFailure(AppFailure error) {
    final locale = _locale;
    final mapped = mapFailure(error);
    final attempts = mapped.attemptsRemaining;
    final fieldErrors = Map<String, List<String>>.from(mapped.fieldErrors);
    final code = error.code;
    var otpBlocked = state.otpBlocked;
    var codeResetCounter = state.codeResetCounter;
    if (code == 'OTP_INVALID') {
      final base = error.message ?? authText(locale, 'otp_invalid');
      final message = attempts == null
          ? base
          : '$base ${authAttemptsRemaining(locale, attempts)}';
      fieldErrors['code'] = [message];
    } else if (code == 'OTP_EXPIRED') {
      fieldErrors['code'] = [error.message ?? authText(locale, 'otp_invalid')];
      codeResetCounter += 1;
    } else if (code == 'OTP_TOO_MANY_ATTEMPTS') {
      otpBlocked = true;
      codeResetCounter += 1;
      fieldErrors.clear();
    } else if (code == 'RATE_LIMITED') {
      final retryAfter = mapped.retryAfterSeconds;
      if (retryAfter != null && retryAfter > 0) {
        ref.read(otpCountdownProvider.notifier).startVerifyOnly(retryAfter);
      }
    }
    state = state.copyWith(
      submitting: false,
      failure: error,
      fieldErrors: fieldErrors,
      otpBlocked: otpBlocked,
      attemptsRemaining: code == 'OTP_INVALID' ? attempts : null,
      clearAttemptsRemaining: code != 'OTP_INVALID',
      codeResetCounter: codeResetCounter,
      clearNotice: true,
    );
  }

  void changeIdentifier() {
    ref.read(otpCountdownProvider.notifier).stop();
    state = state.copyWith(
      registerStep: RegisterStep.identifier,
      resetStep: ResetStep.identifier,
      clearNormalizedPhone: true,
      clearNormalizedEmail: true,
      clearRegistrationToken: true,
      clearResetToken: true,
      clearResendAvailableAt: true,
      clearCodeExpiresAt: true,
      clearTokenExpiresAt: true,
      submitting: false,
      resending: false,
      otpBlocked: false,
      dailyLimitReached: false,
      clearFailure: true,
      fieldErrors: const {},
      clearNotice: true,
      clearAttemptsRemaining: true,
      codeResetCounter: state.codeResetCounter + 1,
    );
  }

  /// Backwards-compatible alias for [changeIdentifier].
  void changePhone() => changeIdentifier();

  bool back() {
    if (state.isRegister && state.registerStep == RegisterStep.otp) {
      changeIdentifier();
      return true;
    }
    if (state.isReset && state.resetStep == ResetStep.otp) {
      changeIdentifier();
      return true;
    }
    return false;
  }

  void startAgain() {
    ref.read(otpCountdownProvider.notifier).stop();
    final mode = state.mode;
    if (mode == AuthFlowMode.register) {
      state = AuthFlowState(
        mode: AuthFlowMode.register,
        method: state.method,
        phoneInput: state.phoneInput,
        emailInput: state.emailInput,
        draft: state.draft,
        formResetCounter: state.formResetCounter + 1,
        codeResetCounter: state.codeResetCounter + 1,
      );
    } else {
      state = AuthFlowState(
        mode: AuthFlowMode.resetPassword,
        method: state.method,
        phoneInput: state.phoneInput,
        emailInput: state.emailInput,
        formResetCounter: state.formResetCounter + 1,
        codeResetCounter: state.codeResetCounter + 1,
      );
    }
  }

  Map<String, List<String>> _localizedErrors(Map<String, String?> errors) => {
    for (final entry in errors.entries)
      if (entry.value != null) entry.key: [authText(_locale, entry.value!)],
  };

  Map<String, List<String>> _normalizeServerFields(
    Map<String, List<String>> fields,
  ) {
    final result = <String, List<String>>{};
    for (final entry in fields.entries) {
      final key = entry.key.startsWith('shop.')
          ? entry.key.substring(5)
          : entry.key;
      result.putIfAbsent(key, () => []).addAll(entry.value);
    }
    return result;
  }

  Future<RegistrationOutcome?> submitRegistration({
    String? name,
    String? password,
    String? passwordConfirmation,
    String? accountType,
    String? address,
    String? township,
    String? openingHours,
    String? description,
  }) async {
    if (state.submitting) return null;
    final locale = _locale;
    if (state.mode != AuthFlowMode.register ||
        state.registerStep != RegisterStep.details ||
        state.registrationToken == null) {
      state = state.copyWith(
        failure: AppFailure(
          FailureKind.validation,
          code: 'TOKEN_INVALID',
          message: authText(locale, 'token_invalid'),
        ),
      );
      return null;
    }
    final draft = state.draft;
    final effectiveName = (name ?? draft.name).trim();
    final effectiveAccountType = accountType ?? draft.accountType;
    final effectiveAddress = (address ?? draft.address).trim();
    final effectiveTownship = township ?? draft.township;
    final effectiveOpeningHours = (openingHours ?? draft.openingHours).trim();
    final effectiveDescription = (description ?? draft.description).trim();
    final errors = <String, String?>{
      'name': validateName(effectiveName) == null ? null : 'name',
      'password': validateNewPassword(password ?? '') == null
          ? null
          : 'password_min',
      'password_confirmation':
          validatePasswordConfirmation(
                password ?? '',
                passwordConfirmation ?? '',
              ) ==
              null
          ? null
          : (passwordConfirmation ?? '').isEmpty
          ? 'confirm_required'
          : 'password_mismatch',
      'account_type':
          (effectiveAccountType == AccountTypes.individual ||
              effectiveAccountType == AccountTypes.business)
          ? null
          : 'account_type',
      'address': effectiveAccountType == AccountTypes.business
          ? (effectiveAddress.isEmpty
                ? 'address'
                : effectiveAddress.length > 255
                ? 'address_max'
                : null)
          : null,
      'opening_hours':
          effectiveAccountType == AccountTypes.business &&
              effectiveOpeningHours.length > 255
          ? 'opening_hours_max'
          : null,
      'description':
          effectiveAccountType == AccountTypes.business &&
              effectiveDescription.length > 2000
          ? 'description_max'
          : null,
    };
    final fieldErrors = _localizedErrors(errors);
    if (fieldErrors.isNotEmpty) {
      final failure = AppFailure(
        FailureKind.validation,
        code: 'VALIDATION_ERROR',
        details: fieldErrors,
      );
      state = state.copyWith(
        submitting: false,
        failure: failure,
        fieldErrors: fieldErrors,
        clearNotice: true,
      );
      return null;
    }
    final normalizedPhone = state.isEmail
        ? ''
        : (state.normalizedPhone ??
              normalizeMyanmarPhone(state.phoneInput) ??
              '');
    state = state.copyWith(
      submitting: true,
      clearFailure: true,
      fieldErrors: const {},
      clearNotice: true,
    );
    final input = RegisterInput(
      registrationToken: state.registrationToken!,
      name: effectiveName,
      password: password ?? '',
      passwordConfirmation: passwordConfirmation ?? '',
      accountType: effectiveAccountType,
      address: effectiveAccountType == AccountTypes.business
          ? effectiveAddress
          : null,
      township:
          effectiveAccountType == AccountTypes.business &&
              effectiveTownship != null &&
              effectiveTownship.isNotEmpty
          ? effectiveTownship
          : null,
      locale: apiLanguage(locale),
      deviceName: 'Sone See Yar ${Environment.apiPlatform}',
      platform: Environment.apiPlatform,
      appVersion: Environment.version,
      openingHours:
          effectiveAccountType == AccountTypes.business &&
              effectiveOpeningHours.isNotEmpty
          ? effectiveOpeningHours
          : null,
      description:
          effectiveAccountType == AccountTypes.business &&
              effectiveDescription.isNotEmpty
          ? effectiveDescription
          : null,
    );
    final hold = ref.read(authTransitionHoldProvider.notifier);
    var succeeded = false;
    hold.hold();
    try {
      final repository = ref.read(authRepositoryProvider);
      final session = state.isEmail
          ? await repository.registerWithEmail(input)
          : await repository.register(input);
      if (!ref.mounted) return null;
      await ref.read(authSessionServiceProvider).establish(session);
      String? notice;
      if (input.hasShopExtras) {
        final phone = normalizedPhone.isNotEmpty
            ? normalizedPhone
            : session.user.phone ?? '';
        final extras = ShopExtrasInput(
          name: effectiveName,
          address: effectiveAddress,
          township: input.township,
          phones: [if (phone.isNotEmpty) phone],
          descriptionLocale: apiLanguage(locale),
          descriptionText: input.description,
          openingHours: input.openingHours,
        );
        try {
          await ref
              .read(shopRepositoryProvider)
              .update(body: AuthDtos.shopExtrasRequest(extras));
          if (ref.mounted) ref.invalidate(shopOverviewProvider);
        } catch (_) {
          notice = authText(locale, 'shop_extras_notice');
        }
      }
      if (!ref.mounted) return null;
      state = state.copyWith(
        submitting: false,
        clearRegistrationToken: true,
        clearResetToken: true,
        clearTokenExpiresAt: true,
        clearFailure: true,
        fieldErrors: const {},
        clearNotice: true,
        clearAttemptsRemaining: true,
      );
      if (notice != null) state = state.copyWith(notice: notice);
      ref.read(otpCountdownProvider.notifier).stop();
      succeeded = true;
      Future<void>.delayed(Duration.zero, hold.release);
      return RegistrationOutcome(session: session, notice: notice);
    } on AppFailure catch (error) {
      if (!ref.mounted) return null;
      _applyRegistrationFailure(error);
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      _applyRegistrationFailure(
        AppFailure(FailureKind.server, message: authText(locale, 'server')),
      );
      return null;
    } finally {
      if (!succeeded) hold.release();
    }
  }

  void _applyRegistrationFailure(AppFailure error) {
    final locale = _locale;
    final mapped = mapFailure(error);
    final fieldErrors = _normalizeServerFields(mapped.fieldErrors);
    final code = error.code;
    if (code == 'TOKEN_INVALID') {
      state = state.copyWith(
        submitting: false,
        failure: error,
        fieldErrors: fieldErrors,
        clearNotice: true,
        clearRegistrationToken: true,
        clearTokenExpiresAt: true,
      );
      return;
    }
    if (code == 'PHONE_ALREADY_REGISTERED' && fieldErrors.isEmpty) {
      fieldErrors['phone'] = [
        mapped.formMessage ?? authText(locale, 'phone_invalid'),
      ];
    }
    if (code == 'EMAIL_ALREADY_REGISTERED' && fieldErrors.isEmpty) {
      fieldErrors['email'] = [
        mapped.formMessage ?? authText(locale, 'email_already_registered'),
      ];
    }
    state = state.copyWith(
      submitting: false,
      failure: error,
      fieldErrors: fieldErrors,
      clearNotice: true,
    );
  }

  Future<bool> submitResetPassword({
    required String password,
    required String passwordConfirmation,
  }) async {
    if (state.submitting) return false;
    final locale = _locale;
    if (state.mode != AuthFlowMode.resetPassword ||
        state.resetStep != ResetStep.newPassword ||
        state.resetToken == null) {
      state = state.copyWith(
        failure: AppFailure(
          FailureKind.validation,
          code: 'TOKEN_INVALID',
          message: authText(locale, 'token_invalid'),
        ),
      );
      return false;
    }
    final errors = <String, String?>{
      'password': validateNewPassword(password) == null ? null : 'password_min',
      'password_confirmation':
          validatePasswordConfirmation(password, passwordConfirmation) == null
          ? null
          : passwordConfirmation.isEmpty
          ? 'confirm_required'
          : 'password_mismatch',
    };
    final fieldErrors = _localizedErrors(errors);
    if (fieldErrors.isNotEmpty) {
      final failure = AppFailure(
        FailureKind.validation,
        code: 'VALIDATION_ERROR',
        details: fieldErrors,
      );
      state = state.copyWith(
        submitting: false,
        failure: failure,
        fieldErrors: fieldErrors,
        clearNotice: true,
      );
      return false;
    }
    state = state.copyWith(
      submitting: true,
      clearFailure: true,
      fieldErrors: const {},
      clearNotice: true,
    );
    try {
      final repository = ref.read(authRepositoryProvider);
      if (state.isEmail) {
        await repository.resetEmailPassword(
          resetToken: state.resetToken!,
          password: password,
        );
      } else {
        await repository.resetPassword(
          resetToken: state.resetToken!,
          password: password,
        );
      }
      if (!ref.mounted) return false;
      ref.read(otpCountdownProvider.notifier).stop();
      state = state.copyWith(
        submitting: false,
        resetStep: ResetStep.done,
        clearResetToken: true,
        clearTokenExpiresAt: true,
        clearFailure: true,
        fieldErrors: const {},
        clearNotice: true,
        clearAttemptsRemaining: true,
        codeResetCounter: state.codeResetCounter + 1,
      );
      return true;
    } on AppFailure catch (error) {
      if (!ref.mounted) return false;
      _applyResetFailure(error);
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      _applyResetFailure(
        AppFailure(FailureKind.server, message: authText(locale, 'server')),
      );
      return false;
    }
  }

  void _applyResetFailure(AppFailure error) {
    final locale = _locale;
    final mapped = mapFailure(error);
    final fieldErrors = _normalizeServerFields(mapped.fieldErrors);
    final code = error.code;
    if (code == 'TOKEN_INVALID') {
      if (!fieldErrors.containsKey('form')) {
        fieldErrors.clear();
      }
      state = state.copyWith(
        submitting: false,
        failure: error,
        fieldErrors: fieldErrors,
        clearNotice: true,
        clearResetToken: true,
        clearTokenExpiresAt: true,
      );
      return;
    }
    if (code == 'VALIDATION_ERROR' &&
        !fieldErrors.containsKey('password') &&
        fieldErrors.isEmpty) {
      fieldErrors['password'] = [authText(locale, 'password_min')];
    }
    state = state.copyWith(
      submitting: false,
      failure: error,
      fieldErrors: fieldErrors,
      clearNotice: true,
    );
  }
}
