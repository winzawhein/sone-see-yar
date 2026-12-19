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
  static const _key = 'theme_mode';
  static const _legacyKey = 'dark_mode';

  @override
  ThemeMode build() => ThemeMode.light;

  Future<void> restore() async {
    try {
      final prefs = SharedPreferencesAsync();
      final stored = await prefs.getString(_key);
      if (stored == 'dark') {
        state = ThemeMode.dark;
        return;
      }
      if (stored == 'light') {
        state = ThemeMode.light;
        return;
      }
      final legacy = await prefs.getBool(_legacyKey) ?? false;
      state = legacy ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      state = ThemeMode.light;
    }
  }

  Future<void> setDark(bool dark) async {
    state = dark ? ThemeMode.dark : ThemeMode.light;
    try {
      await SharedPreferencesAsync().setString(_key, dark ? 'dark' : 'light');
    } catch (_) {
      /* In-memory theme still changes immediately. */
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == ThemeMode.dark) return setDark(true);
    if (mode == ThemeMode.light) return setDark(false);
    state = mode;
    try {
      await SharedPreferencesAsync().setString(_key, 'light');
    } catch (_) {
      /* no-op */
    }
  }

  Future<void> toggle() => setDark(state != ThemeMode.dark);
}
