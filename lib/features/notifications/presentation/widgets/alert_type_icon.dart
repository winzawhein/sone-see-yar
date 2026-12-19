import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/entities/notification_item.dart';

class AlertTypeVisual {
  const AlertTypeVisual({required this.icon, required this.color});
  final IconData icon;
  final Color color;
}

AlertTypeVisual alertTypeVisual(String type, AppPalette palette) {
  final danger = palette.isDark ? const Color(0xffffbaba) : palette.destructive;
  final warning = palette.warning;
  final success = palette.success;
  final brand = palette.brand;
  final purple = palette.isDark
      ? const Color(0xffc6b6ff)
      : const Color(0xff6d4de0);
  return switch (type) {
    NotificationTypes.listingRemoved => AlertTypeVisual(
      icon: LucideIcons.trash2,
      color: danger,
    ),
    NotificationTypes.listingExpiring || NotificationTypes.listingExpired =>
      AlertTypeVisual(icon: LucideIcons.clock, color: warning),
    NotificationTypes.orderPaid => AlertTypeVisual(
      icon: LucideIcons.circleCheck,
      color: success,
    ),
    NotificationTypes.orderRejected => AlertTypeVisual(
      icon: LucideIcons.circleX,
      color: danger,
    ),
    NotificationTypes.featuredStarted || NotificationTypes.featuredEnded =>
      AlertTypeVisual(icon: LucideIcons.sparkles, color: brand),
    NotificationTypes.announcement => AlertTypeVisual(
      icon: LucideIcons.megaphone,
      color: purple,
    ),
    NotificationTypes.accountSuspended => AlertTypeVisual(
      icon: LucideIcons.shieldAlert,
      color: danger,
    ),
    NotificationTypes.chatMessage => AlertTypeVisual(
      icon: LucideIcons.messageCircle,
      color: brand,
    ),
    _ => AlertTypeVisual(icon: LucideIcons.bell, color: brand),
  };
}

/// Circular translucent glass tile holding a notification type icon.
class AlertIconTile extends StatelessWidget {
  const AlertIconTile({
    super.key,
    required this.type,
    this.size = 44,
    this.iconSize,
  });

  final String type;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final visual = alertTypeVisual(type, palette);
    final tintA = Color.alphaBlend(
      visual.color.withValues(alpha: palette.isDark ? 0.18 : 0.10),
      palette.ice.first,
    );
    final tintB = Color.alphaBlend(
      visual.color.withValues(alpha: palette.isDark ? 0.10 : 0.06),
      palette.ice.last,
    );
    final radius = BorderRadius.circular(999);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: palette.rim),
        boxShadow: [
          BoxShadow(
            color: visual.color.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [tintA, tintB],
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, .45, 1],
                      colors: [
                        Colors.white.withValues(
                          alpha: palette.isDark ? 0.16 : 0.4,
                        ),
                        Colors.white.withValues(alpha: 0),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Center(
              child: Icon(
                visual.icon,
                size: iconSize ?? size * 0.47,
                color: visual.color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
