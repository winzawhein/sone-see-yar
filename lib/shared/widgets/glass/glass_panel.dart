import 'package:sone_see_yar/core/services/taps.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../frost.dart';

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.radius = 24,
    this.blur = 22,
    this.padding = EdgeInsets.zero,
    this.auth = false,
    this.shadow = true,
    this.colors,
    this.rim,
    this.highlight = true,
  });

  final Widget child;
  final double radius;
  final double blur;
  final EdgeInsetsGeometry padding;
  final bool auth;
  final bool shadow;
  final List<Color>? colors;
  final Color? rim;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final fill =
        colors ?? (auth ? [palette.authPaper, palette.authPaper] : palette.ice);
    final border = rim ?? (auth ? palette.authBorder : palette.rim);
    return Frost(
      radius: radius,
      blur: blur,
      colors: fill,
      rim: border.toARGB32(),
      shadow: shadow,
      shadowColor: palette.shadow,
      shadowBlur: auth ? 44 : 18,
      shadowOffset: auth ? const Offset(0, 20) : const Offset(0, 5),
      highlight: highlight,
      child: Padding(padding: padding, child: child),
    );
  }
}

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: semanticLabel,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap == null ? null : tap(onTap!),
      child: GlassPanel(radius: radius, padding: padding, child: child),
    ),
  );
}
