import 'package:flutter/widgets.dart';

/// Round up to common sizes to reuse decoded thumbnails across screens.
int thumbnailWidth(BuildContext context, double logicalWidth) {
  final pixels = logicalWidth * MediaQuery.devicePixelRatioOf(context);
  return ((pixels / 64).ceil() * 64).clamp(64, 1024);
}
