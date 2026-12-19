import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/services/taps.dart';

/// Pill toggle styled in brand gradient when on. State lives in Riverpod.
class GlassToggle extends StatelessWidget {
  const GlassToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.enabled = true,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final active = enabled && onChanged != null;
    return Semantics(
      toggled: value,
      button: true,
      enabled: active,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: active ? tap(() => onChanged!(!value)) : null,
        child: SizedBox(
          width: 52,
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 46,
              height: 27,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: value
                    ? LinearGradient(colors: palette.ctaGradient)
                    : null,
                color: value
                    ? null
                    : palette.isDark
                    ? const Color(0x22ffffff)
                    : const Color(0x33cfd9ed),
                border: Border.all(
                  color: value
                      ? Colors.white.withValues(alpha: 0.42)
                      : palette.line,
                ),
                boxShadow: value
                    ? [
                        BoxShadow(
                          color: const Color(0x381453d5),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 21,
                  height: 21,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x2a233d75),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
