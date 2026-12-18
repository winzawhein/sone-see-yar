import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xff245aca);
  static const ink = Color(0xff111c34);
  static const background = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xfff3f7ff),
      Color(0xffdfedff),
      Color(0xffeeebff),
      Color(0xfff3f7ff),
    ],
  );
}
