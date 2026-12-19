import 'package:flutter/material.dart';

import '../../../../l10n/strings.dart';

class DashboardBarChart extends StatelessWidget {
  const DashboardBarChart({
    super.key,
    required this.values,
    required this.labels,
    required this.color,
    required this.title,
    required this.semanticsSummary,
    this.height = 156,
  });

  final List<int> values;
  final List<DateTime?> labels;
  final Color color;
  final String title;
  final String semanticsSummary;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xff92caff)
        : const Color(0xff52617b);
    final empty = values.isEmpty || values.every((value) => value <= 0);
    return Semantics(
      container: true,
      label: '$title. $semanticsSummary',
      image: true,
      child: SizedBox(
        height: height,
        child: CustomPaint(
          painter: _BarChartPainter(
            values: values,
            labels: labels,
            color: color,
            lineColor: const Color(0x3352617b),
            labelColor: palette,
            emptyLabel: context.tr('No activity yet', 'လုပ်ဆောင်မှု မရှိသေးပါ'),
            empty: empty,
          ),
        ),
      ),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter({
    required this.values,
    required this.labels,
    required this.color,
    required this.lineColor,
    required this.labelColor,
    required this.emptyLabel,
    required this.empty,
  });

  final List<int> values;
  final List<DateTime?> labels;
  final Color color;
  final Color lineColor;
  final Color labelColor;
  final String emptyLabel;
  final bool empty;

  @override
  void paint(Canvas canvas, Size size) {
    const bottomPadding = 24.0;
    final chartHeight = size.height - bottomPadding;
    if (chartHeight <= 0) return;
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = chartHeight * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    canvas.drawLine(
      Offset(0, chartHeight),
      Offset(size.width, chartHeight),
      linePaint,
    );
    if (empty || values.isEmpty) {
      final painter = TextPainter(
        text: TextSpan(
          text: emptyLabel,
          style: TextStyle(color: labelColor, fontSize: 12),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width);
      painter.paint(
        canvas,
        Offset(
          (size.width - painter.width) / 2,
          (chartHeight - painter.height) / 2,
        ),
      );
      return;
    }
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final count = values.length;
    final slot = size.width / count;
    final barWidth = (slot * 0.56).clamp(2.0, 14.0);
    final barPaint = Paint()..color = color;
    for (var i = 0; i < count; i++) {
      final value = values[i];
      final fraction = maxValue == 0 ? 0.0 : value / maxValue;
      final barHeight = (chartHeight * fraction).clamp(0.0, chartHeight);
      final left = slot * i + (slot - barWidth) / 2;
      final rect = Rect.fromLTWH(
        left,
        chartHeight - barHeight,
        barWidth,
        barHeight,
      );
      if (barHeight > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rect,
            Radius.circular(barWidth / 2),
          ),
          barPaint,
        );
      }
      final label = labels.length > i ? labels[i] : null;
      final showLabel =
          label != null &&
          (i == 0 ||
              i == count - 1 ||
              (count > 1 && (count - 1 - i) % 6 == 0));
      if (showLabel) {
        final text = '${label.month}/${label.day}';
        final painter = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(color: labelColor, fontSize: 9.5),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        var x = left + barWidth / 2 - painter.width / 2;
        if (x < 0) x = 0;
        if (x + painter.width > size.width) {
          x = size.width - painter.width;
        }
        painter.paint(canvas, Offset(x, chartHeight + 6));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.labels != labels ||
      oldDelegate.color != color ||
      oldDelegate.empty != empty;
}
