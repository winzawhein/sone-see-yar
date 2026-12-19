import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../frost.dart';

enum GlassChipVariant { brand, success, warning, danger, neutral, glass }

/// Pill chip used for listing/order statuses, verified badges and points.
class GlassChip extends StatelessWidget {
  const GlassChip({
    super.key,
    required this.label,
    this.variant = GlassChipVariant.glass,
    this.icon,
    this.dot = false,
  });

  final String label;
  final GlassChipVariant variant;
  final IconData? icon;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final (foreground, background) = switch (variant) {
      GlassChipVariant.brand => (
        palette.isDark ? palette.brand : const Color(0xff245aca),
        palette.isDark
            ? const Color(0x2692caff)
            : const Color(0x1f245aca),
      ),
      GlassChipVariant.success => (palette.success, palette.successBg),
      GlassChipVariant.warning => (palette.warning, palette.warningBg),
      GlassChipVariant.danger => (
        palette.isDark ? const Color(0xffffbaba) : palette.destructive,
        palette.destructiveSoft,
      ),
      GlassChipVariant.neutral => (
        palette.muted,
        palette.isDark
            ? const Color(0x14ffffff)
            : const Color(0x99ffffff),
      ),
      GlassChipVariant.glass => (palette.ink, palette.ice.first),
    };
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: variant == GlassChipVariant.glass
              ? palette.rim
              : foreground.withValues(alpha: palette.isDark ? 0.24 : 0.14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ] else if (icon != null) ...[
            Icon(icon, size: 12, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
    if (variant == GlassChipVariant.glass) {
      return Frost(
        radius: 999,
        blur: 16,
        rim: palette.rim.toARGB32(),
        colors: palette.ice,
        shadow: false,
        highlight: false,
        child: chip,
      );
    }
    return chip;
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.variant = GlassChipVariant.neutral,
    this.icon,
    this.dot = false,
  });
  final String label;
  final GlassChipVariant variant;
  final IconData? icon;
  final bool dot;

  @override
  Widget build(BuildContext context) => GlassChip(
    label: label,
    variant: variant,
    icon: icon,
    dot: dot,
  );
}
