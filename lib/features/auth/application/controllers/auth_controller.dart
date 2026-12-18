import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/environment.dart';
import '../../../../core/services/session.dart';
import '../../domain/usecases/sign_in.dart';
import '../providers/auth_providers.dart';

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);

class AuthController extends AsyncNotifier<void> {
  @override
  void build() {}
  Future<void> login(String phone, String password) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final signIn = SignIn(ref.read(authRepositoryProvider));
      final token = await signIn((
        phone: phone,
        password: password,
        device: 'Sone See Yar ${Environment.platform}',
      ));
      await ref.read(sessionProvider.notifier).save(token);
    });
  }

  Future<void> logout() async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      try {
        await ref.read(authRepositoryProvider).logout();
      } finally {
        await ref.read(sessionProvider.notifier).clear();
      }
    });
  }
}
