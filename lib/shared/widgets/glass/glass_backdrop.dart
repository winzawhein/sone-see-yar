import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import 'brand_emblem.dart';

/// Main app backdrop blobs (without SafeArea) used behind glass pages.
class GlassBackdropBlobs extends StatelessWidget {
  const GlassBackdropBlobs({super.key});
  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: palette.bg),
          Positioned(
            top: -160,
            left: -130,
            width: 430,
            height: 650,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.25, -0.35),
                  radius: 0.85,
                  colors: [
                    palette.isDark
                        ? const Color(0x2e88cffc)
                        : const Color(0x4088cffc),
                    const Color(0x0088cffc),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 60,
            right: -170,
            width: 430,
            height: 680,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.25, -0.2),
                  radius: 0.85,
                  colors: [
                    palette.isDark
                        ? const Color(0x2eb6a2ff)
                        : const Color(0x38b6a2ff),
                    const Color(0x00b6a2ff),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-screen auth backdrop: colored radial blobs, linear base gradient and
/// two translucent wave ribbons across the top.
class AuthBackdrop extends StatelessWidget {
  const AuthBackdrop({super.key});
  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: palette.authBackground,
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.92, -0.34),
                radius: 0.9,
                colors: [
                  palette.authRadialOne.withValues(alpha: 0.62),
                  palette.authRadialOne.withValues(alpha: 0),
                ],
                stops: const [0, .54],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.88, -0.66),
                radius: 0.88,
                colors: [
                  palette.authRadialTwo.withValues(alpha: 0.62),
                  palette.authRadialTwo.withValues(alpha: 0),
                ],
                stops: const [0, .56],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: -MediaQuery.sizeOf(context).width * 0.14,
            width: MediaQuery.sizeOf(context).width * 1.28,
            height: 580,
            child: CustomPaint(
              painter: AuthWavePainter(
                colors: palette.authWave,
                strokeA: palette.authWaveStrokeA,
                strokeB: palette.authWaveStrokeB,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AuthWavePainter extends CustomPainter {
  const AuthWavePainter({
    required this.colors,
    required this.strokeA,
    required this.strokeB,
  });

  final List<Color> colors;
  final Color strokeA;
  final Color strokeB;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / 480, size.height / 580);

    final ribbonOne = Path()
      ..moveTo(-40, 100)
      ..cubicTo(160, 40, 144, 386, 510, 97)
      ..lineTo(520, 320)
      ..cubicTo(165, 475, 130, 135, -40, 241)
      ..close();
    final ribbonTwo = Path()
      ..moveTo(-10, 280)
      ..quadraticBezierTo(100, 365, 300, 191)
      ..quadraticBezierTo(410, 100, 515, 120)
      ..lineTo(510, 500)
      ..quadraticBezierTo(80, 530, -10, 280)
      ..close();

    final shader = LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: colors,
      stops: const [0, .48, 1],
    ).createShader(const Rect.fromLTWH(-40, 0, 580, 580));

    canvas.drawPath(ribbonOne, Paint()..shader = shader);
    canvas.drawPath(
      ribbonOne,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = strokeA,
    );
    canvas.drawPath(ribbonTwo, Paint()..shader = shader);
    canvas.drawPath(
      ribbonTwo,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = strokeB,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(AuthWavePainter oldDelegate) =>
      oldDelegate.colors != colors ||
      oldDelegate.strokeA != strokeA ||
      oldDelegate.strokeB != strokeB;
}

/// Glass backdrop with brand wave + emblem for splash/gate states.
class AuthSplash extends StatelessWidget {
  const AuthSplash({super.key});
  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      backgroundColor: palette.authBackground.first,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const AuthBackdrop(),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(
                  size: const Size(45, 48),
                  painter: BrandMark(
                    currentColor: palette.isDark
                        ? const Color(0xffcfe4ff)
                        : const Color(0xff102f60),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: palette.authAccent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
