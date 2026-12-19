import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../l10n/strings.dart';
import 'glass_buttons.dart';
import 'glass_panel.dart';

class GlassEmptyState extends StatelessWidget {
  const GlassEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.ctaLabel,
    this.onCta,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String? ctaLabel;
  final VoidCallback? onCta;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: GlassPanel(
        radius: 22,
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.isDark
                    ? const Color(0x1f92caff)
                    : const Color(0x14245aca),
                border: Border.all(color: palette.rim),
              ),
              child: Icon(icon, size: 25, color: palette.brand),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.ink,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
            if (body != null && body!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: palette.muted,
                  fontSize: 13,
                  height: 1.55,
                ),
              ),
            ],
            if (ctaLabel != null && onCta != null) ...[
              const SizedBox(height: 16),
              GlassSecondaryButton(
                label: ctaLabel!,
                onPressed: onCta,
                minHeight: 46,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class GlassErrorState extends StatelessWidget {
  const GlassErrorState({
    super.key,
    required this.message,
    required this.onRetry,
    this.title,
  });

  final String message;
  final String? title;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return GlassPanel(
      radius: 22,
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.destructiveSoft,
              border: Border.all(color: palette.rim),
            ),
            child: Icon(
              LucideIcons.cloudOff,
              size: 25,
              color: palette.destructive,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title ?? context.tr('Could not load', 'မရယူနိုင်ပါ'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.ink,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.muted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          GlassPrimaryButton(
            label: context.tr('Retry', 'ထပ်စမ်း'),
            onPressed: onRetry,
            auth: false,
            minHeight: 46,
          ),
        ],
      ),
    );
  }
}

class GlassLoading extends StatelessWidget {
  const GlassLoading({super.key, this.cards = 3, this.cardHeight = 88});
  final int cards;
  final double cardHeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < cards; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _SkeletonPulse(height: cardHeight),
        ],
      ],
    );
  }
}

class _SkeletonPulse extends ConsumerStatefulWidget {
  const _SkeletonPulse({required this.height});
  final double height;
  @override
  ConsumerState<_SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends ConsumerState<_SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Opacity(
        opacity: 0.55 + (_controller.value * 0.35),
        child: GlassPanel(
          radius: 20,
          padding: const EdgeInsets.all(14),
          child: SizedBox(
            height: widget.height - 28,
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: palette.line.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 13,
                        width: 170,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: palette.line.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        height: 11,
                        width: 110,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: palette.line.withValues(alpha: 0.45),
                        ),
                      ),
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
