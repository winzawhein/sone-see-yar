import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../core/storage/snapshots.dart';
import '../../l10n/strings.dart';

String offlineTitle(BuildContext context) =>
    context.tr('No internet connection', 'အင်တာနက်ချိတ်ဆက်မှု မရှိပါ', '无网络连接');

bool isOfflineFailure(Object? error) => error is AppFailure && error.isOffline;

/// A short burst of motion, then a static illustration until the next retry.
class OfflineSignal extends StatelessWidget {
  const OfflineSignal({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          duration: reduced
              ? Duration.zero
              : const Duration(milliseconds: 3600),
          tween: Tween(begin: reduced ? 1.0 : 0.0, end: 1.0),
          builder: (_, t, _) => CustomPaint(
            size: compact ? const Size(36, 28) : const Size(164, 108),
            painter: _CloudSignal(reduced ? 1 : t, dark, compact),
          ),
        ),
      ),
    );
  }
}

class _CloudSignal extends CustomPainter {
  const _CloudSignal(this.t, this.dark, this.compact);
  final double t;
  final bool dark, compact;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 164, size.height / 108);
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    final phase = 4 * math.pi * t;
    final float = math.sin(phase);
    final ink = Paint()..isAntiAlias = true;
    if (!compact) {
      const blue = Color(0xff539bff);
      canvas.drawCircle(
        Offset.zero,
        48 + 3 * float,
        ink..color = blue.withValues(alpha: dark ? .16 : .1),
      );
      for (final x in [-1, 1]) {
        final center = Offset(62.0 * x, -14.0 * x + 5 * float);
        final r = 5.0 + x * float;
        final star = Path()
          ..moveTo(0, -r)
          ..quadraticBezierTo(0, 0, r, 0)
          ..quadraticBezierTo(0, 0, 0, r)
          ..quadraticBezierTo(0, 0, -r, 0)
          ..quadraticBezierTo(0, 0, 0, -r);
        canvas.drawPath(
          star.shift(center),
          ink..color = dark ? const Color(0xffa9caff) : const Color(0xff768efa),
        );
        canvas.drawCircle(
          Offset(53.0 * x, 24.0 * x - 4 * float),
          2.5,
          ink..color = const Color(0xff5bc9e9),
        );
      }
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(0, 43),
          width: 60 + 8 * float,
          height: 6,
        ),
        ink..color = blue.withValues(alpha: .20),
      );
    }
    canvas.translate(0, 4 * float - 3);
    if (compact) canvas.scale(1.42);
    final cloud = Path()
      ..moveTo(-29, 29)
      ..cubicTo(-55, 29, -58, -10, -31, -12)
      ..cubicTo(-24, -42, 17, -45, 27, -16)
      ..cubicTo(56, -16, 60, 29, 30, 29)
      ..close();
    final bounds = cloud.getBounds();
    canvas.drawPath(
      cloud,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff50d7fa), Color(0xff3479f6), Color(0xff6350dc)],
        ).createShader(bounds),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = compact ? 6 : 4;
    canvas.drawPath(
      cloud,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0x99ffffff),
    );
    const dot = Offset(0, 12);
    for (final r in [15.0, 26.0]) {
      final glow = (1 + math.sin(phase * 2 - r / 7)) / 2;
      canvas.drawArc(
        Rect.fromCircle(center: dot, radius: r),
        -2.34,
        1.54,
        false,
        line
          ..color = Colors.white.withValues(
            alpha: t == 1 ? 1 : .48 + .52 * glow,
          ),
      );
    }
    canvas.drawCircle(dot, compact ? 4.5 : 3, ink..color = Colors.white);
    const badge = Offset(33, 20);
    canvas.drawCircle(
      badge,
      15,
      ink..color = dark ? const Color(0xff202c49) : Colors.white,
    );
    canvas.drawCircle(badge, 12.5, ink..color = const Color(0xfffb536e));
    line
      ..color = Colors.white
      ..strokeWidth = 3;
    canvas.drawLine(
      badge - const Offset(4, 4),
      badge + const Offset(4, 4),
      line,
    );
    canvas.drawLine(
      badge - const Offset(4, -4),
      badge + const Offset(4, -4),
      line,
    );
  }

  @override
  bool shouldRepaint(_CloudSignal old) =>
      old.t != t || old.dark != dark || old.compact != compact;
}

/// Covers routes without a data panel, including forms and cached screens.
class OfflineNotice extends ConsumerWidget {
  const OfflineNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(onlineProvider.select((s) => s.value == false))) {
      return const SizedBox.shrink();
    }
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 6,
      left: 12,
      right: 12,
      child: IgnorePointer(
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(seconds: 3),
            builder: (_, t, child) {
              final visibility = math.min(1.0, math.min(t, 1 - t) * 10);
              if (t == 1) return const SizedBox.shrink();
              if (reduced) return child!;
              return Transform.translate(
                offset: Offset(0, -16 * (1 - visibility)),
                child: Opacity(opacity: visibility, child: child),
              );
            },
            child: Material(
              elevation: 4,
              shadowColor: Colors.black26,
              color: const Color(0xff182744),
              borderRadius: BorderRadius.circular(26),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 7, 16, 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const OfflineSignal(compact: true),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        offlineTitle(context),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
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
