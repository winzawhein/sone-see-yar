import '../../app/theme/app_colors.dart';
import '../../core/services/taps.dart';

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

const ink = Color(0xff122039),
    blue = Color(0xff245aca),
    muted = Color(0xff52617b);

class Frost extends StatelessWidget {
  const Frost({
    super.key,
    required this.child,
    this.radius = 40,
    this.blur = 0,
    this.colors,
    this.rim,
    this.shadow = true,
    this.shadowColor = const Color(0x16233560),
    this.shadowBlur = 15,
    this.shadowOffset = const Offset(0, 5),
    this.highlight = true,
  });

  final Widget child;
  final double radius, blur;
  final List<Color>? colors;
  final int? rim;
  final bool shadow;
  final Color shadowColor;
  final double shadowBlur;
  final Offset shadowOffset;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final r = BorderRadius.circular(radius);
    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        border: Border.all(
          color: rim == null
              ? (palette.isDark ? palette.rim : const Color(0xbbffffff))
              : Color(rim!),
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              colors ??
              (palette.isDark
                  ? palette.ice
                  : const [Color(0xe5ffffff), Color(0x76ffffff)]),
        ),
      ),
      child: highlight
          ? Stack(
              children: [
                child,
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: r,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0, .16, 1],
                          colors: [
                            palette.isDark
                                ? const Color(0x19ffffff)
                                : const Color(0x55ffffff),
                            Color(0x00ffffff),
                            Color(0x00ffffff),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : child,
    );
    if (blur > 0) {
      surface = ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: surface,
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: shadowColor,
                  offset: shadowOffset,
                  blurRadius: shadowBlur,
                ),
              ]
            : null,
      ),
      child: surface,
    );
  }
}

class GlassBack extends StatelessWidget {
  const GlassBack({super.key, this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 14),
      child: Center(
        child: Semantics(
          button: true,
          label: MaterialLocalizations.of(context).backButtonTooltip,
          child: Frost(
            radius: 999,
            blur: 20,
            rim: palette.rim.toARGB32(),
            colors: palette.ice,
            child: SizedBox.square(
              dimension: 42,
              child: BackButton(
                color: palette.ink,
                onPressed: tap(
                  onPressed ?? () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FormLabel extends StatelessWidget {
  const FormLabel(this.label, {super.key, required this.child});
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: TextStyle(
          color: AppPalette.of(context).ink,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          height: 1.7,
        ),
      ),
      const SizedBox(height: 5),
      Frost(
        radius: 15,
        rim: AppPalette.of(context).rim.toARGB32(),
        colors: AppPalette.of(context).ice,
        child: Theme(
          data: Theme.of(context).copyWith(
            inputDecorationTheme: InputDecorationTheme(
              hintStyle: TextStyle(color: AppPalette.of(context).muted),
              errorStyle: TextStyle(color: AppPalette.of(context).destructive),
              filled: false,
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(13),
            ),
          ),
          child: child,
        ),
      ),
    ],
  );
}
