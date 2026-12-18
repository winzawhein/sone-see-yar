import 'package:flutter/material.dart';

import 'app_colors.dart';

ThemeData _theme(AppPalette palette) {
  final brightness = palette.isDark ? Brightness.dark : Brightness.light;
  return ThemeData(
    brightness: brightness,
    extensions: [palette],
    appBarTheme: AppBarTheme(
      centerTitle: true,
      backgroundColor: palette.bg,
      foregroundColor: palette.ink,
      elevation: 0,
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: palette.ink,
      ),
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
    ),
    scaffoldBackgroundColor: palette.bg,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.isDark
          ? const Color(0x14ffffff)
          : Colors.white70,
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

final appTheme = _theme(AppPalette.light);
final appDarkTheme = _theme(AppPalette.dark);
