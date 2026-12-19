import 'package:flutter/material.dart';

class BrandMark extends CustomPainter {
  const BrandMark({this.dark = false});
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 335 < size.height / 358
        ? size.width / 335
        : size.height / 358;
    canvas.save();
    canvas.translate(
      (size.width - 335 * scale) / 2,
      (size.height - 358 * scale) / 2,
    );
    canvas.scale(scale);
    canvas.drawPath(
      Path()
        ..moveTo(0, 320)
        ..lineTo(0, 86)
        ..lineTo(83, 0)
        ..lineTo(317, 0)
        ..lineTo(242, 78)
        ..lineTo(110, 78)
        ..lineTo(74, 115)
        ..lineTo(74, 194)
        ..lineTo(225, 194)
        ..lineTo(173, 249)
        ..lineTo(72, 249)
        ..close(),
      Paint()..color = dark ? const Color(0xffcfe4ff) : const Color(0xff173955),
    );
    canvas.drawPath(
      Path()
        ..moveTo(335, 48)
        ..lineTo(335, 270)
        ..lineTo(253, 358)
        ..lineTo(22, 358)
        ..lineTo(95, 284)
        ..lineTo(221, 284)
        ..lineTo(259, 244)
        ..lineTo(259, 176)
        ..lineTo(99, 176)
        ..lineTo(156, 116)
        ..lineTo(268, 116)
        ..close(),
      Paint()..color = dark ? const Color(0xff44daca) : const Color(0xff00867e),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(BrandMark oldDelegate) => oldDelegate.dark != dark;
}
