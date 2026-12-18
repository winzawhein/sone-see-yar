import 'package:flutter/services.dart';

VoidCallback tap(VoidCallback action) => () {
  HapticFeedback.lightImpact();
  action();
};
