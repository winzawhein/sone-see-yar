import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/action_bar.dart';
import '../../../../shared/widgets/glass/glass_backdrop.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';

/// Shared shell for Profile sub-pages: radial glass backdrop, page header and
/// floating Profile-active bottom navigation.
class ProfileSubPageScaffold extends ConsumerWidget {
  const ProfileSubPageScaffold({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.onBack,
    this.showNav = true,
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final VoidCallback? onBack;
  final bool showNav;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    return Scaffold(
      extendBody: showNav,
      backgroundColor: palette.bg,
      bottomNavigationBar: showNav ? const ActionBar(index: 4) : null,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const GlassBackdropBlobs(),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                GlassPageHeader(
                  title: title,
                  trailing: trailing,
                  onBack:
                      onBack ??
                      () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/profile');
                        }
                      },
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Centered max-width content column for tablet layouts.
class ProfileContentWidth extends StatelessWidget {
  const ProfileContentWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: child,
    ),
  );
}
