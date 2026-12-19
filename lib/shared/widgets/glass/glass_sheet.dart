import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import 'glass_buttons.dart';
import 'glass_panel.dart';

/// Modal glass bottom sheet with handle, title and close button.
class GlassBottomSheet extends StatelessWidget {
  const GlassBottomSheet({
    super.key,
    required this.title,
    required this.child,
    this.onClose,
    this.padding = const EdgeInsets.fromLTRB(18, 10, 18, 20),
  });

  final String title;
  final Widget child;
  final VoidCallback? onClose;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return GlassPanel(
      radius: 28,
      blur: 26,
      padding: EdgeInsets.zero,
      colors: [
        palette.isDark ? const Color(0xf2253248) : const Color(0xf5ffffff),
        palette.isDark ? const Color(0xf51b263a) : const Color(0xe9eef5ff),
      ],
      child: SafeArea(
        top: false,
        child: Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.muted.withValues(alpha: 0.38),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GlassIconButton(
                    icon: LucideIcons.x,
                    semanticLabel:
                        MaterialLocalizations.of(context).closeButtonTooltip,
                    size: 36,
                    iconSize: 18,
                    onTap:
                        onClose ?? () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> showGlassBottomSheet<T>({
  required BuildContext context,
  required String title,
  required Widget Function(BuildContext context) builder,
  bool isScrollControlled = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    elevation: 0,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        left: 10,
        right: 10,
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom + 6,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.88,
          maxWidth: 520,
        ),
        child: GlassBottomSheet(
          title: title,
          onClose: () => Navigator.of(sheetContext).maybePop(),
          child: builder(sheetContext),
        ),
      ),
    ),
  );
}
