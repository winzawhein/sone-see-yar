import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme/app_colors.dart';
import '../../l10n/strings.dart';
import '../../shared/widgets/glass/glass_backdrop.dart';
import '../../shared/widgets/glass/glass_dialog.dart';
import '../../shared/widgets/glass/glass_panel.dart';
import '../../shared/widgets/action_bar.dart';

class RoutePlaceholderPage extends StatelessWidget {
  const RoutePlaceholderPage({
    super.key,
    required this.title,
    this.tab,
    this.message,
  });

  final String title;
  final int? tab;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      extendBody: tab != null,
      bottomNavigationBar: tab == null ? null : ActionBar(index: tab!),
      backgroundColor: palette.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const GlassBackdropBlobs(),
          SafeArea(
            bottom: tab == null,
            child: Column(
              children: [
                GlassPageHeader(
                  title: title,
                  onBack: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/');
                    }
                  },
                ),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
                      child: GlassPanel(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.sparkles, color: palette.brand),
                            const SizedBox(height: 10),
                            Text(
                              message ??
                                  context.tr(
                                    'This screen is coming soon.',
                                    'ဤမျက်နှာကို မကြာမီ ရရှိပါမည်။',
                                  ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: palette.ink,
                                fontSize: 14,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
