import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xff007e73);
  static const ink = Color(0xff132850);
  static const background = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xffbcefe6), Color(0xffe6efff), Color(0xfffafbff)],
  );
}
