import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../providers/auth_providers.dart';
import 'auth_controller.dart';

final googleAuthControllerProvider =
    NotifierProvider.autoDispose<GoogleAuthController, GoogleAuthState>(
      GoogleAuthController.new,
    );

class GoogleAuthState {
  const GoogleAuthState({this.submitting = false, this.failure});

  final bool submitting;
  final AppFailure? failure;
}

class GoogleAuthController extends Notifier<GoogleAuthState> {
  @override
  GoogleAuthState build() => const GoogleAuthState();

  Future<bool> signIn() async {
    if (state.submitting) return false;
    state = const GoogleAuthState(submitting: true);
    try {
      final idToken = await ref
          .read(googleIdTokenProvider)
          .obtainFirebaseIdToken();
      if (!ref.mounted) return false;
      if (idToken == null || idToken.trim().isEmpty) {
        state = const GoogleAuthState();
        return false;
      }
      await ref.read(authControllerProvider.notifier).loginWithGoogle(idToken);
      if (!ref.mounted) return true;
      state = const GoogleAuthState();
      return true;
    } on AppFailure catch (error) {
      if (ref.mounted) state = GoogleAuthState(failure: error);
      return false;
    } catch (_) {
      if (ref.mounted) {
        state = const GoogleAuthState(
          failure: AppFailure(
            FailureKind.unauthorized,
            code: 'GOOGLE_SIGN_IN_FAILED',
          ),
        );
      }
      return false;
    }
  }

  void clear() {
    if (!state.submitting && state.failure != null) {
      state = const GoogleAuthState();
    }
  }
}
