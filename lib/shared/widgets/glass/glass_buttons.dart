import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/services/taps.dart';
import '../frost.dart';

class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    lowerBound: 0.90,
    upperBound: 1.0,
    value: 1.0,
    duration: const Duration(milliseconds: 240),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _reducedMotion() => MediaQuery.of(context).disableAnimations;

  void _down() {
    if (!widget.enabled || _reducedMotion()) return;
    _controller.animateTo(
      0.94,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
    );
  }

  void _up() {
    if (!widget.enabled || _reducedMotion()) return;
    _controller.animateTo(
      1.0,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutBack,
    );
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.enabled && widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: interactive ? (_) => _down() : null,
      onTapUp: interactive ? (_) => _up() : null,
      onTapCancel: interactive ? _up : null,
      onTap: interactive ? tap(widget.onTap!) : null,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, child) => Transform.scale(
          scale: _controller.value,
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.size = 42,
    this.iconSize = 21,
    this.enabled = true,
    this.badge,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String semanticLabel;
  final double size;
  final double iconSize;
  final bool enabled;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: Tooltip(
        message: semanticLabel,
        child: PressScale(
          enabled: enabled,
          onTap: enabled ? onTap : null,
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Frost(
                  radius: 999,
                  blur: 23,
                  rim: palette.rim.toARGB32(),
                  colors: palette.ice,
                  child: SizedBox.square(
                    dimension: size,
                    child: Center(
                      child: Icon(
                        icon,
                        size: iconSize,
                        color: enabled ? palette.ink : palette.muted,
                      ),
                    ),
                  ),
                ),
                if (badge != null && badge! > 0)
                  Positioned(
                    right: -3,
                    top: -4,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(colors: palette.ctaGradient),
                        border: Border.all(color: palette.bg, width: 1.5),
                      ),
                      child: Text(
                        badge! > 99 ? '99+' : '$badge',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GlassPrimaryButton extends StatelessWidget {
  const GlassPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.auth = true,
    this.destructive = false,
    this.semanticLabel,
    this.minHeight,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool auth;
  final bool destructive;
  final String? semanticLabel;
  final double? minHeight;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final enabled = onPressed != null && !loading;
    final colors = destructive
        ? [palette.destructive, palette.destructive]
        : auth
        ? [palette.authCtaStart, palette.authCtaEnd]
        : palette.ctaGradient;
    final radius = BorderRadius.circular(auth ? 17 : 16);
    final height = minHeight ?? (auth ? 51 : 52);
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel ?? label,
      child: PressScale(
        enabled: enabled,
        onTap: enabled ? onPressed : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Container(
            constraints: BoxConstraints(minHeight: height),
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: auth ? const Alignment(-1, -0.3) : Alignment.topLeft,
                end: auth ? const Alignment(1, 0.3) : Alignment.bottomRight,
                colors: colors,
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: auth ? 0.34 : 0.55),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: destructive
                      ? palette.destructive.withValues(alpha: 0.25)
                      : const Color(0x382553d2),
                  blurRadius: 17,
                  offset: Offset(0, auth ? 7 : 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0, .28, 1],
                            colors: [
                              Colors.white.withValues(alpha: 0.28),
                              Colors.white.withValues(alpha: 0),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (loading) ...[
                          const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                        ] else if (icon != null) ...[
                          Icon(icon, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (!loading && icon == null) ...[
                          const SizedBox(width: 8),
                          const Icon(
                            LucideIcons.arrowRight,
                            color: Colors.white,
                            size: 21,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlassSecondaryButton extends StatelessWidget {
  const GlassSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.minHeight = 50,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final enabled = onPressed != null && !loading;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: PressScale(
        enabled: enabled,
        onTap: enabled ? onPressed : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Frost(
            radius: 16,
            blur: 20,
            rim: palette.rim.toARGB32(),
            colors: palette.ice,
            shadowColor: palette.shadow,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (loading) ...[
                      SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: palette.brand,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ] else if (icon != null) ...[
                      Icon(icon, size: 18, color: palette.brand),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.brand,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlassTextButton extends StatelessWidget {
  const GlassTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
    this.textAlign = TextAlign.center,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final accent = color ?? palette.authAccent;
    return TextButton(
      onPressed: onPressed == null ? null : tap(onPressed!),
      style: TextButton.styleFrom(
        foregroundColor: accent,
        minimumSize: const Size(44, 40),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        tapTargetSize: MaterialTapTargetSize.padded,
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.4,
        ),
      ),
      child: Text(
        label,
        textAlign: textAlign,
        style: TextStyle(
          color: onPressed == null ? palette.muted : accent,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.4,
        ),
      ),
    );
  }
}

class GlassPillButton extends StatelessWidget {
  const GlassPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon = LucideIcons.languages,
    this.semanticLabel,
    this.height = 42,
  });

  final String label;
  final VoidCallback onTap;
  final IconData icon;
  final String? semanticLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      button: true,
      label: semanticLabel ?? label,
      child: PressScale(
        onTap: onTap,
        child: Frost(
          radius: 24,
          blur: 23,
          rim: palette.rim.toARGB32(),
          colors: palette.ice,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 17, color: palette.ink),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
