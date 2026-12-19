import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter/material.dart';

/// Shared sweep shimmer used by every loading skeleton in the app.
///
/// Keeping one implementation makes Home, Chat, Alerts, Profile and the rest
/// of the loading states animate identically. Reduced motion holds a static
/// gradient instead of animating.
class GlassShimmer extends StatefulWidget {
  const GlassShimmer({super.key, required this.child});
  final Widget child;

  @override
  State<GlassShimmer> createState() => _GlassShimmerState();
}

class _GlassShimmerState extends State<GlassShimmer>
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
      _wave.value = 0.5;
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
    final highlight = dark ? const Color(0xff42526b) : const Color(0xfff7faff);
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
              colors: [base, highlight, base],
            ).createShader(rect),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

class GlassSkeleton extends StatelessWidget {
  const GlassSkeleton({
    super.key,
    this.height = 52,
    this.rows = 1,
    this.columns = 1,
  });
  final double height;
  final int rows, columns;

  @override
  Widget build(BuildContext context) {
    return GlassShimmer(
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: 0,
          maxHeight: double.infinity,
          fit: OverflowBoxFit.deferToChild,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int r = 0; r < rows; r++)
                Padding(
                  padding: EdgeInsets.only(top: r == 0 ? 0 : 12),
                  child: Row(
                    children: [
                      for (int i = 0; i < columns; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            height: height,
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
    );
  }
}
