import 'package:sone_see_yar/shared/widgets/glass/glass_buttons.dart';
import 'package:sone_see_yar/app/theme/app_colors.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/features/notifications/application/controllers/unread_count_controller.dart';
import 'package:sone_see_yar/features/notifications/presentation/widgets/alerts_nav_badge.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/features/chat/application/controllers/chat_controller.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:sone_see_yar/l10n/strings.dart';
import 'package:sone_see_yar/shared/widgets/frost.dart';

import 'offline_signal.dart';

class ActionBar extends StatefulWidget {
  const ActionBar({super.key, this.index = 0});
  final int index;

  @override
  State<ActionBar> createState() => _ActionBarState();
}

class _ActionBarState extends State<ActionBar> with TickerProviderStateMixin {
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );
  late final _fade = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 200),
  );
  ScrollNotificationObserverState? _observer;
  double _anchor = 0;
  bool _away = false;
  bool _reduced = false;
  bool _current = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (current && !_current) {
      _anchor = 0;
      _setAway(false);
    }
    _current = current;
    final observer = ScrollNotificationObserver.maybeOf(context);
    if (observer == _observer) return;
    _observer?.removeListener(_onScroll);
    _observer = observer;
    _observer?.addListener(_onScroll);
  }

  void _setAway(bool away) {
    if (_away == away) return;
    _away = away;
    _slide.animateTo(
      away ? 1 : 0,
      curve: Curves.ease,
      duration: _reduced ? Duration.zero : _slide.duration,
    );
    _fade.animateTo(
      away ? 0 : 1,
      curve: Curves.ease,
      duration: _reduced ? Duration.zero : _fade.duration,
    );
  }

  void _onScroll(ScrollNotification event) {
    if (!_current ||
        event is! ScrollUpdateNotification ||
        event.depth != 0 ||
        event.metrics.axis != Axis.vertical) {
      return;
    }
    final m = event.metrics;
    final y =
        m.pixels.clamp(m.minScrollExtent, m.maxScrollExtent) -
        m.minScrollExtent;
    if (y <= 5 || y < _anchor - 9) {
      _setAway(false);
      _anchor = y;
    } else if (y > _anchor + 16) {
      if (y > 40) _setAway(true);
      _anchor = y;
    }
  }

  @override
  void dispose() {
    _observer?.removeListener(_onScroll);
    _slide.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onFocusChange: (focused) {
      if (focused) _setAway(false);
    },
    child: AnimatedBuilder(
      animation: _slide,
      child: FadeTransition(
        opacity: _fade,
        child: _BarContent(index: widget.index),
      ),
      // The bar already includes the safe area and 12 px of bottom padding.
      builder: (_, child) => IgnorePointer(
        ignoring: _away,
        child: FractionalTranslation(
          translation: Offset(0, _slide.value),
          child: Transform.translate(
            offset: Offset(0, 28 * _slide.value),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class _BarContent extends StatelessWidget {
  const _BarContent({required this.index});
  final int index;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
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
              boxShadow: [
                BoxShadow(
                  color: palette.shadow.withValues(alpha: 0.16),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Frost(
              blur: 20,
              shadow: false,
              rim: palette.rim.toARGB32(),
              colors: palette.isDark
                  ? const [Color(0xed293c56), Color(0xe6152035)]
                  : palette.ice,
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

class NavItem extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final isAlerts = route == '/notifications';
    final isChat = route == '/chat';
    final authenticated = isAlerts || isChat
        ? ref.watch(sessionProvider.select((state) => state.isAuthenticated))
        : false;
    final unread = isAlerts
        ? ref.watch(unreadCountProvider)
        : isChat && authenticated
        ? ref.watch(unreadProvider.select((value) => value.value ?? 0))
        : 0;
    final semanticLabel = authenticated && unread > 0
        ? context.tr(
            '$label, $unread unread',
            '$label၊ မဖတ်ရသေး $unread ခု',
            '$label，$unread 条未读',
          )
        : label;
    final color = active ? palette.brand : palette.muted;
    return Semantics(
      button: true,
      selected: active,
      label: semanticLabel,
      excludeSemantics: true,
      child: PressScale(
        onTap: () {
          if (active) {
            if (create) context.go('/');
            return;
          }
          if (create) {
            context.push(route);
          } else {
            context.go(route);
          }
        },
        child: AnimatedContainer(
          duration: reduced ? Duration.zero : const Duration(milliseconds: 180),
          height: 48,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: active ? palette.activePill : null,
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
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            const Color(0xff90d5ff),
                            ...palette.ctaGradient,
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
                        turns: active ? 0.375 : 0,
                        duration: reduced
                            ? Duration.zero
                            : const Duration(milliseconds: 300),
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
                    if (isChat)
                      MessageBadge(color, count: unread)
                    else if (route == '/notifications')
                      AlertsNavBadge(color: color)
                    else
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
  const RetryPanel(
    this.retry, {
    super.key,
    this.saved = false,
    this.label,
    this.error,
  });
  final Object? error;
  final VoidCallback retry;
  final bool saved;
  final String? label;
  @override
  Widget build(BuildContext context) => Center(
    child: TextButton.icon(
      onPressed: tap(retry),
      icon: saved || isOfflineFailure(error)
          ? const OfflineSignal(compact: true)
          : const Icon(Icons.refresh),
      label: Text(
        isOfflineFailure(error)
            ? '${offlineTitle(context)} · ${context.tr("Retry", "ထပ်စမ်း")}'
            : label ??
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

class MessageBadge extends StatelessWidget {
  const MessageBadge(this.color, {super.key, required this.count});
  final Color color;
  final int count;
  @override
  Widget build(BuildContext context) {
    return Badge.count(
      count: count,
      isLabelVisible: count > 0,
      child: Icon(LucideIcons.messageCircle, size: 20, color: color),
    );
  }
}
