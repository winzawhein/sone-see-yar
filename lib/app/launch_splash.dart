import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../shared/widgets/glass/brand_emblem.dart';

/// Keeps the router mounted behind the reveal. The launch layer never adds a
/// route and is removed completely after its first run.
class LaunchSplash extends StatefulWidget {
  const LaunchSplash({super.key, this.child, this.dark, this.burmese = false});

  final Widget? child;
  final bool? dark;
  final bool burmese;

  @override
  State<LaunchSplash> createState() => _LaunchSplashState();
}

class _LaunchSplashState extends State<LaunchSplash>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1550),
  );
  static const _hold = .74;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(LaunchSplash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.child == null) != (widget.child == null)) _syncMotion();
  }

  void _syncMotion() {
    if (_motion.value == 1) return;
    final target = widget.child == null ? _hold : 1.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.value = target;
    } else if (_motion.value < target) {
      _motion.animateTo(target);
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark =
        widget.dark ??
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final name = widget.burmese ? 'ဆုံဆည်းရာ' : 'Sone See Yar';
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child ?? const SizedBox.shrink(),
          AnimatedBuilder(
            animation: _motion,
            builder: (context, _) {
              final t = _motion.value;
              if (t == 1) return const SizedBox.shrink();
              final exit = const Interval(
                _hold,
                1,
                curve: Curves.easeInOut,
              ).transform(t);
              final lift = const Interval(
                .04,
                .46,
                curve: Curves.easeOutCubic,
              ).transform(t);
              final title = const Interval(
                .24,
                .54,
                curve: Curves.easeOutCubic,
              ).transform(t);
              return AbsorbPointer(
                child: BlockSemantics(
                  child: AnnotatedRegion<SystemUiOverlayStyle>(
                    value: dark
                        ? SystemUiOverlayStyle.light
                        : SystemUiOverlayStyle.dark,
                    child: Opacity(
                      opacity: 1 - exit,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: dark
                                ? const [
                                    Color(0xff0b182d),
                                    Color(0xff102e3d),
                                    Color(0xff11172e),
                                  ]
                                : const [
                                    Color(0xfff9fcff),
                                    Color(0xffdef6f5),
                                    Color(0xffe9ebff),
                                  ],
                          ),
                        ),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Transform.scale(
                              scale: 1 + .07 * exit,
                              child: SizedBox.square(
                                dimension: 320,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Positioned.fill(
                                      child: RepaintBoundary(
                                        child: CustomPaint(
                                          painter: _LaunchGlass(t, lift, dark),
                                        ),
                                      ),
                                    ),
                                    if (widget.child != null)
                                      Positioned(
                                        top: 201,
                                        left: 12,
                                        right: 12,
                                        child: Opacity(
                                          opacity: title,
                                          child: Transform.translate(
                                            offset: Offset(0, 14 * (1 - title)),
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                name,
                                                style: TextStyle(
                                                  fontSize: widget.burmese
                                                      ? 28
                                                      : 30,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: widget.burmese
                                                      ? 0
                                                      : -1.3,
                                                  color: dark
                                                      ? Colors.white
                                                      : const Color(0xff112d49),
                                                  height: 1.5,
                                                ),
                                              ),
                                            ),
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
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LaunchGlass extends CustomPainter {
  const _LaunchGlass(this.t, this.lift, this.dark);
  final double t, lift;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2 - 38 * lift);
    final pulse = const Interval(
      .06,
      .72,
      curve: Curves.easeOutQuad,
    ).transform(t);
    final halo = Rect.fromCircle(center: Offset.zero, radius: 120);
    canvas.drawCircle(
      Offset.zero,
      120,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color(0xff15b9b0).withValues(alpha: .23 * lift),
            const Color(0x0015b9b0),
          ],
        ).createShader(halo),
    );
    for (final delay in [0.0, .18]) {
      final p = ((pulse - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (p == 0 || p == 1) continue;
      canvas.drawCircle(
        Offset.zero,
        60 + 57 * p,
        Paint()
          ..color = (dark ? const Color(0xff62ebe2) : Colors.white).withValues(
            alpha: .65 * math.sin(p * math.pi),
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    final scale = .84 + .16 * lift + .045 * math.sin(math.pi * lift);
    canvas.scale(scale);
    final tile = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 124, height: 124),
      const Radius.circular(36),
    );
    final path = Path()..addRRect(tile);
    canvas.drawShadow(
      path,
      const Color(0xff174b73).withValues(alpha: .26 * lift),
      16,
      false,
    );
    canvas.drawRRect(
      tile,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xff315268), Color(0xff112239)]
              : const [Color(0xffffffff), Color(0xffeaf7ff)],
        ).createShader(tile.outerRect),
    );
    canvas.drawRRect(
      tile.deflate(.8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: dark ? .28 : .94),
    );
    canvas.save();
    canvas.translate(-36, -39);
    BrandMark(dark: dark).paint(canvas, const Size(72, 78));
    canvas.restore();
    final sweep = const Interval(
      .20,
      .67,
      curve: Curves.easeInOut,
    ).transform(t);
    if (sweep > 0 && sweep < 1) {
      canvas.save();
      canvas.clipRRect(tile);
      canvas.rotate(.36);
      final strip = Rect.fromCenter(
        center: Offset(-115 + 230 * sweep, 0),
        width: 58,
        height: 190,
      );
      canvas.drawRect(
        strip,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x00ffffff), Color(0x88ffffff), Color(0x00ffffff)],
          ).createShader(strip),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_LaunchGlass old) => t != old.t || dark != old.dark;
}
