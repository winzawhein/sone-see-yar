import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:sone_see_yar/l10n/strings.dart';
import 'package:sone_see_yar/shared/widgets/frost.dart';

class ActionBar extends StatelessWidget {
  const ActionBar({super.key, this.index = 0});
  final int index;
  @override
  Widget build(BuildContext context) {
    final labels = [
      context.tr('Home', 'ပင်မ'),
      context.tr('Messages', 'စာများ'),
      context.tr('Post listing', 'တင်မည်'),
      context.tr('Alerts', 'အသိပေးချက်'),
      context.tr('Profile', 'ကိုယ်ရေး'),
    ];
    const icons = [
      LucideIcons.house,
      LucideIcons.messageCircle,
      LucideIcons.plus,
      LucideIcons.bell,
      LucideIcons.userRound,
    ];
    const routes = ['/', '/chat', '/publish', '/notifications', '/profile'];
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Center(
          heightFactor: 1,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 410),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x29172748),
                  blurRadius: 28,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Frost(
              blur: 20,
              shadow: false,
              rim: 0xeeffffff,
              colors: const [
                Color(0xf2ffffff),
                Color(0x85ffffff),
                Color(0xc9e7efff),
              ],
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: Row(
                  children: [
                    for (var i = 0; i < 5; i++)
                      Expanded(
                        child: NavItem(
                          icon: icons[i],
                          label: labels[i],
                          route: routes[i],
                          active: i == index,
                          create: i == 2,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NavItem extends StatelessWidget {
  const NavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.route,
    required this.active,
    required this.create,
  });
  final IconData icon;
  final String label, route;
  final bool active, create;
  @override
  Widget build(BuildContext context) {
    final color = active ? blue : muted;
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap(() {
          if (active) {
            if (create) context.go('/');
            return;
          }
          if (create) {
            context.push(route);
          } else {
            context.go(route);
          }
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 48,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: active ? const Color(0x24688fff) : null,
            borderRadius: BorderRadius.circular(32),
          ),
          child: create
              ? Tooltip(
                  message: label,
                  child: Center(
                    child: Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white54),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xff90d5ff),
                            Color(0xff4085fa),
                            Color(0xff355eea),
                            Color(0xff684deb),
                          ],
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x451453d5),
                            blurRadius: 14,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: AnimatedRotation(
                        turns: active ? 0.125 : 0,
                        duration: const Duration(milliseconds: 300),
                        child: const Icon(
                          LucideIcons.plus,
                          color: Colors.white,
                          size: 23,
                        ),
                      ),
                    ),
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 20, color: color),
                    const SizedBox(height: 3),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          style: TextStyle(
                            color: color,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class RetryPanel extends StatelessWidget {
  const RetryPanel(this.retry, {super.key, this.saved = false, this.label});
  final VoidCallback retry;
  final bool saved;
  final String? label;
  @override
  Widget build(BuildContext context) => Center(
    child: TextButton.icon(
      onPressed: tap(retry),
      icon: Icon(saved ? Icons.cloud_off : Icons.refresh),
      label: Text(
        label ??
            (saved
                ? context.tr(
                    'Saved copy · Refresh',
                    'သိမ်းထားသောဒေတာ · ပြန်ရယူရန်',
                  )
                : context.tr(
                    'Check connection · Retry',
                    'လိုင်းစစ်ပြီး ပြန်ကြိုးစားပါ',
                  )),
      ),
    ),
  );
}
