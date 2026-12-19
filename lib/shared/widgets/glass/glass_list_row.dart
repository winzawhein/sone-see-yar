import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/services/taps.dart';
import 'glass_chip.dart';

/// Standard glass list row (title, optional subtitle, leading, trailing).
class GlassListRow extends StatelessWidget {
  const GlassListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.showDivider = false,
    this.enabled = true,
    this.semanticLabel,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showDivider;
  final bool enabled;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final row = Semantics(
      button: onTap != null,
      enabled: enabled,
      label: semanticLabel ?? title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled && onTap != null ? tap(onTap!) : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
            decoration: showDivider
                ? BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: palette.line, width: 1),
                    ),
                  )
                : null,
            child: Row(
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            color: palette.muted,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 10),
                  trailing!,
                ] else if (onTap != null) ...[
                  const SizedBox(width: 6),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 19,
                    color: palette.muted,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return row;
  }
}

class GlassIconTile extends StatelessWidget {
  const GlassIconTile({
    super.key,
    required this.icon,
    this.size = 42,
    this.color,
    this.background,
  });

  final IconData icon;
  final double size;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: background ??
            (palette.isDark
                ? const Color(0x1f92caff)
                : const Color(0x14245aca)),
        border: Border.all(color: palette.rim),
      ),
      child: Icon(icon, size: size * 0.48, color: color ?? palette.brand),
    );
  }
}

class GlassNotice extends StatelessWidget {
  const GlassNotice({
    super.key,
    required this.message,
    this.icon = LucideIcons.info,
    this.tone = GlassChipVariant.brand,
  });
  final String message;
  final IconData icon;
  final GlassChipVariant tone;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final color = switch (tone) {
      GlassChipVariant.danger => palette.isDark
          ? const Color(0xffffbaba)
          : palette.authError,
      GlassChipVariant.success => palette.success,
      GlassChipVariant.warning => palette.warning,
      _ => palette.brand,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: palette.isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color,
                fontSize: 12.5,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
