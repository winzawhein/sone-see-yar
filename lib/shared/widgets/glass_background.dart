import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: palette.bg),
        Positioned(
          top: -160,
          left: -130,
          width: 430,
          height: 650,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.25, -0.35),
                  radius: 0.85,
                  colors: [
                    (palette.isDark
                            ? const Color(0x2e88cffc)
                            : const Color(0x4088cffc)),
                    const Color(0x0088cffc),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 60,
          right: -170,
          width: 430,
          height: 680,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.25, -0.2),
                  radius: 0.85,
                  colors: [
                    (palette.isDark
                            ? const Color(0x2eb6a2ff)
                            : const Color(0x38b6a2ff)),
                    const Color(0x00b6a2ff),
                  ],
                ),
              ),
            ),
          ),
        ),
        SafeArea(child: child),
      ],
    );
  }
}
