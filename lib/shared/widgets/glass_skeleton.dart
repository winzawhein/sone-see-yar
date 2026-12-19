import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter/material.dart';

class GlassSkeleton extends StatefulWidget {
  const GlassSkeleton({
    super.key,
    this.height = 52,
    this.rows = 1,
    this.columns = 1,
  });
  final double height;
  final int rows, columns;
  @override
  State<GlassSkeleton> createState() => _GlassSkeletonState();
}

class _GlassSkeletonState extends State<GlassSkeleton>
    with SingleTickerProviderStateMixin {
  late final _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1450),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _wave.stop();
    } else if (!_wave.isAnimating) {
      _wave.repeat();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? const Color(0xff293649) : const Color(0xffdce6f5);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _wave,
        builder: (_, child) {
          final x = _wave.value * 4 - 2;
          return ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (rect) => LinearGradient(
              begin: Alignment(x - .85, -.2),
              end: Alignment(x + .85, .2),
              colors: [
                base,
                dark ? const Color(0xff42526b) : const Color(0xfff7faff),
                base,
              ],
            ).createShader(rect),
            child: child,
          );
        },
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minHeight: 0,
            maxHeight: double.infinity,
            fit: OverflowBoxFit.deferToChild,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int r = 0; r < widget.rows; r++)
                  Padding(
                    padding: EdgeInsets.only(top: r == 0 ? 0 : 12),
                    child: Row(
                      children: [
                        for (int i = 0; i < widget.columns; i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              height: widget.height,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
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
    );
  }
}
