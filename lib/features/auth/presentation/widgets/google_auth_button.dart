import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/frost.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';

class GoogleAuthButton extends StatelessWidget {
  const GoogleAuthButton({
    super.key,
    required this.onPressed,
    this.loading = false,
    this.label,
  });

  final VoidCallback? onPressed;
  final bool loading;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final enabled = onPressed != null && !loading;
    final text =
        label ??
        context.tr(
          'Continue with Google',
          'Google ဖြင့် ဆက်လုပ်မည်',
          '使用 Google 继续',
        );
    return Semantics(
      button: true,
      enabled: enabled,
      label: text,
      child: PressScale(
        enabled: enabled,
        onTap: enabled ? onPressed : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: Frost(
            radius: 17,
            blur: 20,
            rim: palette.authBorder.toARGB32(),
            colors: [palette.authPaper, palette.authPaper],
            shadowColor: palette.shadow,
            shadowBlur: 12,
            shadowOffset: const Offset(0, 4),
            child: Container(
              constraints: const BoxConstraints(minHeight: 51),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (loading)
                    SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: palette.authAccent,
                      ),
                    )
                  else
                    const GoogleMark(),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      loading
                          ? context.tr('Waiting…', 'စောင့်နေသည်…', '请稍候…')
                          : text,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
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
    );
  }
}

class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      label: context.tr('or', 'သို့မဟုတ်', '或'),
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Expanded(child: Container(height: 1, color: palette.authBorder)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  context.tr('or', 'သို့မဟုတ်', '或'),
                  style: TextStyle(
                    color: palette.authHint,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(child: Container(height: 1, color: palette.authBorder)),
            ],
          ),
        ),
      ),
    );
  }
}

class GoogleMark extends StatelessWidget {
  const GoogleMark({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _GoogleMarkPainter()),
  );
}

class _GoogleMarkPainter extends CustomPainter {
  static const _blue = Color(0xff4285F4);
  static const _green = Color(0xff34A853);
  static const _yellow = Color(0xffFBBC05);
  static const _red = Color(0xffEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.save();
    canvas.scale(scale);
    final center = const Offset(12, 12);
    final rect = Rect.fromCircle(center: center, radius: 8.4);
    final stroke = 4.2;
    Paint paint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    double rad(double degrees) => degrees * math.pi / 180;

    // Top (red), left (yellow), bottom (green), right/bar (blue).
    canvas.drawArc(rect, rad(-172), rad(125), false, paint(_red));
    canvas.drawArc(rect, rad(137), rad(82), false, paint(_yellow));
    canvas.drawArc(rect, rad(39), rad(98), false, paint(_green));
    canvas.drawArc(rect, rad(-47), rad(76), false, paint(_blue));
    final bar = Paint()
      ..color = _blue
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(12, 10.1, 8.8, 3.8),
        const Radius.circular(1.2),
      ),
      bar,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
