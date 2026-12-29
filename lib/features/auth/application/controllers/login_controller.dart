import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/environment.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/services/session.dart';
import '../../../../core/validators/auth_rules.dart';
import '../../../../core/validators/phone.dart';
import '../../../../shared/providers/language.dart';
import '../../domain/entities/auth_method.dart';
import '../../domain/entities/login_input.dart';
import '../auth_copy.dart';
import 'auth_controller.dart';

final loginControllerProvider =
    NotifierProvider.autoDispose<LoginController, LoginFormState>(
      LoginController.new,
    );

class LoginFormState {
  const LoginFormState({
    this.method = AuthMethod.email,
    this.submitting = false,
    this.failure,
    this.fieldErrors = const {},
    this.lockoutRemaining = 0,
    this.clearPasswordCounter = 0,
    this.attempted = false,
  });

  final AuthMethod method;
  final bool submitting;
  final AppFailure? failure;
  final Map<String, List<String>> fieldErrors;
  final int lockoutRemaining;
  final int clearPasswordCounter;
  final bool attempted;

  bool get locked => lockoutRemaining > 0;

  LoginFormState copyWith({
    AuthMethod? method,
    bool? submitting,
    AppFailure? failure,
    bool clearFailure = false,
    Map<String, List<String>>? fieldErrors,
    int? lockoutRemaining,
    int? clearPasswordCounter,
    bool? attempted,
  }) => LoginFormState(
    method: method ?? this.method,
    submitting: submitting ?? this.submitting,
    failure: clearFailure ? null : failure ?? this.failure,
    fieldErrors: fieldErrors ?? this.fieldErrors,
    lockoutRemaining: lockoutRemaining ?? this.lockoutRemaining,
    clearPasswordCounter: clearPasswordCounter ?? this.clearPasswordCounter,
    attempted: attempted ?? this.attempted,
  );
}

class LoginController extends Notifier<LoginFormState> {
  Timer? _lockoutTimer;

  @override
  LoginFormState build() {
    ref.onDispose(() {
      _lockoutTimer?.cancel();
      _lockoutTimer = null;
    });
    return const LoginFormState();
  }

  void chooseMethod(AuthMethod method) {
    if (state.method == method) return;
    _lockoutTimer?.cancel();
    _lockoutTimer = null;
    state = state.copyWith(
      method: method,
      submitting: false,
      clearFailure: true,
      fieldErrors: const {},
      lockoutRemaining: 0,
      clearPasswordCounter: state.clearPasswordCounter + 1,
    );
  }

  void clearErrors() {
    if (state.failure == null && state.fieldErrors.isEmpty) return;
    state = state.copyWith(clearFailure: true, fieldErrors: const {});
  }

  Future<bool> submit({
    String? phoneInput,
    String? emailInput,
    String? identifier,
    AuthMethod? method,
    required String password,
  }) async {
    if (state.submitting || state.locked) return false;
    final locale = ref.read(languageProvider);
    final targetMethod =
        method ??
        (emailInput != null
            ? AuthMethod.email
            : phoneInput != null
            ? AuthMethod.phone
            : state.method);
    final raw = targetMethod == AuthMethod.email
        ? (emailInput ?? identifier ?? '')
        : (phoneInput ?? identifier ?? '');
    final fieldErrors = <String, List<String>>{};
    String? normalizedEmail;
    String? normalizedPhone;
    if (targetMethod == AuthMethod.email) {
      final error = validateEmail(raw);
      if (error != null) {
        fieldErrors['email'] = [authText(locale, error)];
      } else {
        normalizedEmail = raw.trim().toLowerCase();
      }
    } else {
      normalizedPhone = normalizeMyanmarPhone(raw);
      if (normalizedPhone == null) {
        fieldErrors['phone'] = [authText(locale, 'phone_invalid')];
      }
    }
    final passwordError = validateLoginPassword(password);
    if (passwordError != null) {
      fieldErrors['password'] = [authText(locale, passwordError)];
    }
    if (fieldErrors.isNotEmpty) {
      final failure = AppFailure(
        FailureKind.validation,
        code: 'VALIDATION_ERROR',
        details: fieldErrors,
      );
      state = state.copyWith(
        method: targetMethod,
        submitting: false,
        failure: failure,
        fieldErrors: fieldErrors,
        attempted: true,
      );
      return false;
    }

    ref.read(authNoticeProvider.notifier).clear();
    state = state.copyWith(
      method: targetMethod,
      submitting: true,
      clearFailure: true,
      fieldErrors: const {},
      attempted: true,
    );
    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(
            LoginInput(
              email: normalizedEmail,
              phone: normalizedPhone,
              password: password,
              deviceName: 'Sone See Yar ${Environment.apiPlatform}',
              platform: Environment.apiPlatform,
              appVersion: Environment.version,
            ),
          );
      if (!ref.mounted) return false;
      state = state.copyWith(
        submitting: false,
        clearFailure: true,
        fieldErrors: const {},
      );
      return true;
    } on AppFailure catch (error) {
      if (!ref.mounted) return false;
      final mapped = mapFailure(error);
      // Validation errors map under their fields; other codes stay form-level.
      final nextFieldErrors = error.code == 'VALIDATION_ERROR'
          ? Map<String, List<String>>.from(mapped.fieldErrors)
          : <String, List<String>>{};
      final retryAfter = mapped.retryAfterSeconds;
      if (retryAfter != null && retryAfter > 0) {
        _startLockout(retryAfter);
      }
      state = state.copyWith(
        submitting: false,
        failure: error,
        fieldErrors: nextFieldErrors,
        clearPasswordCounter: error.code == 'ACCOUNT_SUSPENDED'
            ? state.clearPasswordCounter + 1
            : null,
      );
      return false;
    } catch (error) {
      if (!ref.mounted) return false;
      final failure = AppFailure(
        FailureKind.server,
        message: authText(locale, 'server'),
      );
      state = state.copyWith(
        submitting: false,
        failure: failure,
        fieldErrors: const {},
      );
      return false;
    }
  }

  void clear() {
    _lockoutTimer?.cancel();
    _lockoutTimer = null;
    state = const LoginFormState();
  }

  void _startLockout(int seconds) {
    _lockoutTimer?.cancel();
    state = state.copyWith(lockoutRemaining: seconds);
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!ref.mounted) {
        timer.cancel();
        return;
      }
      final next = state.lockoutRemaining <= 1 ? 0 : state.lockoutRemaining - 1;
      state = state.copyWith(lockoutRemaining: next);
      if (next == 0) {
        timer.cancel();
        _lockoutTimer = null;
      }
    });
  }
}
