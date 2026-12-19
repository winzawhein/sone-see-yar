import 'package:flutter/material.dart';

import 'glass_banner.dart';

export 'glass_banner.dart' show GlassBannerTone;

/// Shows a transient glass-styled toast using the root [ScaffoldMessenger].
void showGlassToast(
  BuildContext context,
  String message, {
  GlassBannerTone tone = GlassBannerTone.success,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) {
    return;
  }
  showGlassToastOn(messenger, message, tone: tone);
}

/// Shows a transient glass-styled toast on a captured messenger.
void showGlassToastOn(
  ScaffoldMessengerState messenger,
  String message, {
  GlassBannerTone tone = GlassBannerTone.success,
}) {
  messenger
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        duration: const Duration(seconds: 3),
        content: GlassBanner(message: message, tone: tone),
      ),
    );
}
