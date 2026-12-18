import 'package:flutter/material.dart';

import 'app_colors.dart';

final appTheme = ThemeData(
  appBarTheme: const AppBarTheme(
    centerTitle: true,
    backgroundColor: Color(0xfff3f7ff),
    foregroundColor: Color(0xff122039),
    titleTextStyle: TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w800,
      color: Color(0xff122039),
    ),
  ),
  colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
  scaffoldBackgroundColor: const Color(0xfff3f7ff),
  inputDecorationTheme: const InputDecorationTheme(
    filled: true,
    fillColor: Colors.white70,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
      borderSide: BorderSide.none,
    ),
  ),
);
