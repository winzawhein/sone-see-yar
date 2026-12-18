import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

final isDarkModeProvider = Provider<bool>(
  (ref) => ref.watch(themeModeProvider) == ThemeMode.dark,
);

class ThemeModeController extends Notifier<ThemeMode> {
  static const _key = 'dark_mode';

  @override
  ThemeMode build() => ThemeMode.light;

  Future<void> restore() async {
    try {
      final dark = await SharedPreferencesAsync().getBool(_key) ?? false;
      state = dark ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      state = ThemeMode.light;
    }
  }

  Future<void> setDark(bool dark) async {
    state = dark ? ThemeMode.dark : ThemeMode.light;
    try {
      await SharedPreferencesAsync().setBool(_key, dark);
    } catch (_) {
      /* In-memory theme still changes immediately. */
    }
  }

  Future<void> toggle() => setDark(state != ThemeMode.dark);
}
