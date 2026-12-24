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
    duration: const Duration(milliseconds: 2800),
  );
  // Pause before the localized name appears if preferences are still loading.
  static const _hold = .16;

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
    final words = widget.burmese
        ? const ['ဆုံ', 'ဆည်း', 'ရာ']
        : const ['Sone ', 'See ', 'Yar'];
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
              final logo = const Interval(
                0,
                .30,
                curve: Curves.easeOutCubic,
              ).transform(t);
              final exit = const Interval(
                .82,
                1,
                curve: Curves.easeInOut,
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
                          gradient: RadialGradient(
                            center: const Alignment(0, -.1),
                            radius: 1.15,
                            colors: dark
                                ? const [Color(0xff123440), Color(0xff0b1526)]
                                : const [Color(0xffffffff), Color(0xffecf7f8)],
                          ),
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Transform.translate(
                                    offset: Offset(0, 34 * (1 - logo)),
                                    child: Transform.scale(
                                      scale: .76 + .24 * logo,
                                      child: CustomPaint(
                                        size: const Size(84, 90),
                                        painter: BrandMark(dark: dark),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Semantics(
                                    label: words.join(),
                                    excludeSemantics: true,
                                    child: DefaultTextStyle(
                                      style: TextStyle(
                                        fontFamily: 'Roboto',
                                        fontSize: widget.burmese ? 27 : 30,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: widget.burmese ? 0 : -.9,
                                        height: 1.55,
                                        color: dark
                                            ? const Color(0xffeaf5ff)
                                            : const Color(0xff173955),
                                        decoration: TextDecoration.none,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          for (var i = 0; i < words.length; i++)
                                            _LaunchWord(
                                              word: words[i],
                                              progress: Interval(
                                                _hold + i * .09,
                                                .36 + i * .09,
                                              ).transform(t),
                                            ),
                                        ],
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
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LaunchWord extends StatelessWidget {
  const _LaunchWord({required this.word, required this.progress});

  final String word;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final lift = Curves.easeOutCubic.transform(progress);
    return Opacity(
      opacity: Curves.easeInOut.transform(progress),
      child: Transform.translate(
        offset: Offset(0, 16 * (1 - lift)),
        child: Text(word, maxLines: 1),
      ),
    );
  }
}
