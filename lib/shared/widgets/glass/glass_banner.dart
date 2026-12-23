import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../frost.dart';
import '../offline_signal.dart';

enum GlassBannerTone { info, error, success, warning }

class GlassBanner extends StatelessWidget {
  const GlassBanner({
    super.key,
    required this.message,
    this.tone = GlassBannerTone.info,
    this.icon,
    this.offline = false,
  });

  final String message;
  final GlassBannerTone tone;
  final IconData? icon;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final (color, background, defaultIcon) = switch (tone) {
      GlassBannerTone.error => (
        palette.isDark ? palette.authError : palette.authError,
        palette.destructiveSoft,
        LucideIcons.circleAlert,
      ),
      GlassBannerTone.success => (
        palette.success,
        palette.successBg,
        LucideIcons.circleCheck,
      ),
      GlassBannerTone.warning => (
        palette.warning,
        palette.warningBg,
        LucideIcons.triangleAlert,
      ),
      GlassBannerTone.info => (
        palette.isDark ? palette.authAccent : palette.authAccent,
        palette.isDark ? const Color(0x1f92caff) : const Color(0x14214dcc),
        LucideIcons.info,
      ),
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: Frost(
        radius: 16,
        blur: 18,
        rim: color.withValues(alpha: palette.isDark ? 0.28 : 0.18).toARGB32(),
        colors: [background, background],
        shadow: false,
        highlight: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (offline)
                const OfflineSignal(compact: true)
              else
                Icon(icon ?? defaultIcon, size: 18, color: color),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
