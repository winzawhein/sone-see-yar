import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/validators/auth_rules.dart';
import '../../../../core/validators/phone.dart';
import '../../../auth/application/controllers/current_user_controller.dart';
import '../../../auth/application/controllers/otp_countdown_controller.dart';
import '../../domain/repositories/profile_repository.dart';
import '../providers/profile_providers.dart';
import 'profile_controller.dart';

enum ChangePhoneStep { phone, code }

class ChangePhoneState {
  const ChangePhoneState({
    this.step = ChangePhoneStep.phone,
    this.phoneInput = '',
    this.normalizedPhone,
    this.sending = false,
    this.verifying = false,
    this.message,
    this.failure,
    this.fieldErrors = const {},
  });

  final ChangePhoneStep step;
  final String phoneInput;
  final String? normalizedPhone;
  final bool sending;
  final bool verifying;
  final String? message;
  final AppFailure? failure;
  final Map<String, List<String>> fieldErrors;

  bool get busy => sending || verifying;

  ChangePhoneState copyWith({
    ChangePhoneStep? step,
    String? phoneInput,
    String? normalizedPhone,
    bool? sending,
    bool? verifying,
    String? message,
    bool clearMessage = false,
    AppFailure? failure,
    bool clearFailure = false,
    Map<String, List<String>>? fieldErrors,
  }) => ChangePhoneState(
    step: step ?? this.step,
    phoneInput: phoneInput ?? this.phoneInput,
    normalizedPhone: normalizedPhone ?? this.normalizedPhone,
    sending: sending ?? this.sending,
    verifying: verifying ?? this.verifying,
    message: clearMessage ? null : (message ?? this.message),
    failure: clearFailure ? null : (failure ?? this.failure),
    fieldErrors: fieldErrors ?? this.fieldErrors,
  );
}

final changePhoneControllerProvider =
    NotifierProvider.autoDispose<ChangePhoneController, ChangePhoneState>(
      ChangePhoneController.new,
    );

class ChangePhoneController extends Notifier<ChangePhoneState> {
  @override
  ChangePhoneState build() => const ChangePhoneState();

  void setPhoneInput(String value) {
    state = state.copyWith(phoneInput: value, fieldErrors: const {});
  }

  void backToPhone() {
    ref.read(otpCountdownProvider.notifier).stop();
    state = state.copyWith(
      step: ChangePhoneStep.phone,
      clearFailure: true,
      clearMessage: true,
      fieldErrors: const {},
    );
  }

  Future<bool> sendOtp({String? phoneInput}) async {
    if (state.busy) return false;
    final input = phoneInput ?? state.phoneInput;
    final normalized = normalizeMyanmarPhone(input);
    if (normalized == null) {
      const code = 'phone_invalid';
      const failure = AppFailure(
        FailureKind.validation,
        code: 'VALIDATION_ERROR',
        details: {
          'phone': [code],
        },
      );
      state = state.copyWith(
        phoneInput: input,
        failure: failure,
        fieldErrors: const {
          'phone': [code],
        },
        clearMessage: true,
      );
      return false;
    }
    state = state.copyWith(
      sending: true,
      phoneInput: input,
      normalizedPhone: normalized,
      clearFailure: true,
      clearMessage: true,
      fieldErrors: const {},
    );
    try {
      final challenge = await ref
          .read(profileRepositoryProvider)
          .sendPhoneChangeOtp(normalized);
      if (!ref.mounted) return false;
      ref.read(otpCountdownProvider.notifier).start(
        resendAfter: challenge.resendAfter,
        expiresIn: challenge.expiresIn,
      );
      state = state.copyWith(
        sending: false,
        step: ChangePhoneStep.code,
        normalizedPhone: challenge.phone,
        message: 'A verification code has been sent.',
      );
      return true;
    } on AppFailure catch (error) {
      if (!ref.mounted) return false;
      final mapped = mapFailure(error);
      var fieldErrors = mapped.fieldErrors;
      if (error.code == 'PHONE_ALREADY_REGISTERED') {
        fieldErrors = {
          ...fieldErrors,
          'phone': [error.message ?? 'This phone number is already registered.'],
        };
      }
      if (error.code == 'OTP_COOLDOWN' || error.code == 'RATE_LIMITED') {
        final retry = mapped.retryAfterSeconds;
        if (retry != null && retry > 0) {
          ref.read(otpCountdownProvider.notifier).startResendOnly(retry);
        }
      }
      state = state.copyWith(
        sending: false,
        failure: error,
        fieldErrors: fieldErrors,
        clearMessage: true,
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        sending: false,
        failure: const AppFailure(FailureKind.server),
        clearMessage: true,
      );
      return false;
    }
  }

  Future<bool> resend() async {
    if (!ref.read(otpCountdownProvider).canResend) return false;
    if (state.step == ChangePhoneStep.code) {
      return sendOtp(phoneInput: state.phoneInput);
    }
    return sendOtp();
  }

  Future<bool> verifyOtp(String code) async {
    if (state.busy) return false;
    final phone = state.normalizedPhone;
    if (phone == null) return false;
    if (validateOtpCode(code) != null) {
      const failure = AppFailure(
        FailureKind.validation,
        code: 'VALIDATION_ERROR',
        details: {
          'code': ['code_format'],
        },
      );
      state = state.copyWith(
        failure: failure,
        fieldErrors: const {
          'code': ['code_format'],
        },
        clearMessage: true,
      );
      return false;
    }
    state = state.copyWith(
      verifying: true,
      clearFailure: true,
      clearMessage: true,
      fieldErrors: const {},
    );
    try {
      final result = await ref
          .read(profileRepositoryProvider)
          .verifyPhoneChange(phone: phone, code: code);
      if (!ref.mounted) return false;
      ref.read(currentUserProvider.notifier).updateUser(result.data);
      ref.invalidate(profileOverviewProvider);
      ref.read(otpCountdownProvider.notifier).stop();
      state = state.copyWith(
        verifying: false,
        message: result.message ?? 'Your phone number has been changed.',
      );
      return true;
    } on AppFailure catch (error) {
      if (!ref.mounted) return false;
      final mapped = mapFailure(error);
      var fieldErrors = mapped.fieldErrors;
      var formMessage = mapped.formMessage;
      if (error.code == 'OTP_INVALID' || error.code == 'OTP_EXPIRED') {
        final message = formMessage ?? 'The verification code is incorrect.';
        fieldErrors = {
          ...fieldErrors,
          'code': [message],
        };
      }
      if (error.code == 'OTP_TOO_MANY_ATTEMPTS') {
        fieldErrors = {
          ...fieldErrors,
          'code': [
            formMessage ??
                'Too many incorrect attempts. Please request a new code.',
          ],
        };
      }
      if (error.code == 'PHONE_ALREADY_REGISTERED') {
        fieldErrors = {
          ...fieldErrors,
          'phone': [
            formMessage ?? 'This phone number is already registered.',
          ],
        };
      }
      if (error.code == 'OTP_COOLDOWN' || error.code == 'RATE_LIMITED') {
        final retry = mapped.retryAfterSeconds;
        if (retry != null && retry > 0) {
          ref.read(otpCountdownProvider.notifier).startResendOnly(retry);
        }
      }
      state = state.copyWith(
        verifying: false,
        failure: error,
        fieldErrors: fieldErrors,
        message: formMessage,
        clearMessage: formMessage == null,
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        verifying: false,
        failure: const AppFailure(FailureKind.server),
        clearMessage: true,
      );
      return false;
    }
  }
}
