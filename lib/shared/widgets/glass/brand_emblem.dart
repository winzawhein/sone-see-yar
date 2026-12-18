import 'package:flutter/material.dart';

class BrandMark extends CustomPainter {
  const BrandMark({
    this.primary = const Color(0xff132850),
    this.accent = const Color(0xff306eef),
    this.currentColor = const Color(0xff102f60),
  });

  final Color primary;
  final Color accent;
  final Color currentColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 42, size.height / 44);
    canvas.drawPath(
      Path()
        ..moveTo(3, 32)
        ..lineTo(3, 12)
        ..lineTo(13, 2)
        ..lineTo(40, 2)
        ..lineTo(32, 10)
        ..lineTo(16, 10)
        ..lineTo(11, 15)
        ..lineTo(11, 23)
        ..close(),
      Paint()..color = primary,
    );
    canvas.drawPath(
      Path()
        ..moveTo(39, 12)
        ..lineTo(39, 32)
        ..lineTo(29, 42)
        ..lineTo(2, 42)
        ..lineTo(10, 34)
        ..lineTo(26, 34)
        ..lineTo(31, 29)
        ..lineTo(31, 21)
        ..close(),
      Paint()..color = accent,
    );
    canvas.drawPath(
      Path()
        ..moveTo(9, 29)
        ..lineTo(20, 16)
        ..lineTo(33, 16)
        ..lineTo(22, 29)
        ..close(),
      Paint()..color = currentColor,
    );
  }

  @override
  bool shouldRepaint(BrandMark oldDelegate) =>
      oldDelegate.primary != primary ||
      oldDelegate.accent != accent ||
      oldDelegate.currentColor != currentColor;
}
