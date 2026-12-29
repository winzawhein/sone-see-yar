import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/environment.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/validators/auth_rules.dart';
import '../../../../core/validators/phone.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/login_input.dart';
import '../providers/auth_providers.dart';
import '../services/auth_session_service.dart';

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);

final authSessionServiceProvider = Provider<AuthSessionService>(
  (ref) => AuthSessionService(ref),
);

class AuthController extends AsyncNotifier<void> {
  Future<AuthSession>? _loginInFlight;
  bool _loggingOut = false;

  @override
  void build() {}

  Future<AuthSession> login(LoginInput input) {
    final existing = _loginInFlight;
    if (existing != null) return existing;
    final future = _performLogin(input);
    _loginInFlight = future;
    return future.whenComplete(() {
      if (identical(_loginInFlight, future)) _loginInFlight = null;
    });
  }

  Future<AuthSession> _performLogin(LoginInput input) async {
    final isEmail = input.isEmail;
    final email = isEmail ? input.email!.trim().toLowerCase() : null;
    final normalizedPhone = isEmail
        ? null
        : normalizeMyanmarPhone(input.phone ?? '');
    final identifierValid = isEmail
        ? (email != null && isValidEmail(email))
        : normalizedPhone != null;
    if (!identifierValid || input.password.isEmpty) {
      final field = isEmail ? 'email' : 'phone';
      final details = <String, List<String>>{
        if (!identifierValid)
          field: [
            isEmail
                ? 'Enter a valid email address.'
                : 'Enter a valid Myanmar mobile number.',
          ],
        if (input.password.isEmpty) 'password': ['Enter your password.'],
      };
      final failure = AppFailure(
        FailureKind.validation,
        code: 'VALIDATION_ERROR',
        details: details,
      );
      state = AsyncError(failure, StackTrace.current);
      throw failure;
    }
    state = const AsyncLoading();
    try {
      final platform = input.platform ?? Environment.apiPlatform;
      final session = await ref
          .read(authRepositoryProvider)
          .login(
            LoginInput(
              email: email,
              phone: normalizedPhone,
              password: input.password,
              deviceName: input.deviceName ?? 'Sone See Yar $platform',
              platform: platform,
              appVersion: input.appVersion ?? Environment.version,
            ),
          );
      await ref.read(authSessionServiceProvider).establish(session);
      if (ref.mounted) state = const AsyncData(null);
      return session;
    } catch (error, stackTrace) {
      if (ref.mounted) state = AsyncError(error, stackTrace);
      rethrow;
    }
  }

  Future<AuthSession> loginWithGoogle(String idToken) async {
    if (idToken.trim().isEmpty) {
      const failure = AppFailure(
        FailureKind.validation,
        code: 'VALIDATION_ERROR',
        message: 'Google sign-in could not be completed. Please try again.',
      );
      state = AsyncError(failure, StackTrace.current);
      throw failure;
    }
    state = const AsyncLoading();
    try {
      final platform = Environment.apiPlatform;
      final session = await ref
          .read(authRepositoryProvider)
          .loginWithGoogle(
            idToken: idToken,
            deviceName: 'Sone See Yar $platform',
            platform: platform,
            appVersion: Environment.version,
          );
      await ref.read(authSessionServiceProvider).establish(session);
      if (ref.mounted) state = const AsyncData(null);
      return session;
    } catch (error, stackTrace) {
      if (ref.mounted) state = AsyncError(error, stackTrace);
      rethrow;
    }
  }

  Future<void> logout({bool all = false}) async {
    if (_loggingOut) return;
    _loggingOut = true;
    state = const AsyncLoading();
    try {
      final repository = ref.read(authRepositoryProvider);
      if (all) {
        await repository.logoutAll();
      } else {
        await repository.logout();
      }
    } catch (_) {
      /* Local session must always be cleared even when the remote call fails. */
    } finally {
      await ref
          .read(authSessionServiceProvider)
          .clearLocal(reason: 'logged_out');
      _loggingOut = false;
      if (ref.mounted) state = const AsyncData(null);
    }
  }

  Future<void> logoutAll() => logout(all: true);
}
