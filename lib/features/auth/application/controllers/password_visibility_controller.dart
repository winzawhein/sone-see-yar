import 'package:flutter_riverpod/flutter_riverpod.dart';

final passwordVisibilityProvider =
    NotifierProvider.autoDispose<PasswordVisibility, Map<String, bool>>(
      PasswordVisibility.new,
    );

class PasswordVisibility extends Notifier<Map<String, bool>> {
  @override
  Map<String, bool> build() => const {};

  void toggle(String key) {
    state = {...state, key: !(state[key] ?? false)};
  }

  void clear(String key) {
    if (!state.containsKey(key)) return;
    state = {...state}..remove(key);
  }
}
