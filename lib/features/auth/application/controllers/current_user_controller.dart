import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../profile/application/providers/profile_providers.dart';
import '../../data/models/auth_dtos.dart';
import '../../domain/entities/current_user.dart';

final currentUserProvider =
    AsyncNotifierProvider<CurrentUserController, CurrentUser?>(
      CurrentUserController.new,
    );

class CurrentUserController extends AsyncNotifier<CurrentUser?> {
  @override
  CurrentUser? build() => null;

  void setFromAuth(CurrentUser user) {
    state = AsyncData(user);
  }

  void updateUser(CurrentUser user) {
    state = AsyncData(user);
  }

  void clear() {
    state = const AsyncData(null);
  }

  Future<void> refresh() async {
    try {
      final payload = await ref.read(profileRepositoryProvider).me();
      state = AsyncData(AuthDtos.currentUser(payload.data));
    } catch (error, stackTrace) {
      if (error is AppFailure &&
          (error.isUnauthorized ||
              error.code == 'ACCOUNT_SUSPENDED' ||
              error.kind == FailureKind.forbidden)) {
        state = const AsyncData(null);
        return;
      }
      state = AsyncError(error, stackTrace);
    }
  }
}
