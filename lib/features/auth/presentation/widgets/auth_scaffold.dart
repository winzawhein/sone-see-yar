import 'package:sone_see_yar/shared/widgets/language_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/route_observer.dart';
import '../../../../core/services/taps.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/providers/language.dart';
import '../../../../shared/widgets/glass/brand_emblem.dart';
import '../../../../shared/widgets/glass/glass_backdrop.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/frost.dart';
import '../../../system/application/controllers/system_controller.dart';

class AuthScaffold extends ConsumerStatefulWidget {
  const AuthScaffold({
    super.key,
    required this.child,
    this.onBack,
    this.showBack = true,
    this.legalNote = true,
  });

  final Widget child;
  final VoidCallback? onBack;
  final bool showBack;
  final bool legalNote;

  @override
  ConsumerState<AuthScaffold> createState() => _AuthScaffoldState();
}

class _AuthScaffoldState extends ConsumerState<AuthScaffold> with RouteAware {
  RouteObserver<PageRoute<dynamic>>? _routeObserver;

  @override
  void initState() {
    super.initState();
    _refreshConfig();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic>) {
      final observer = ref.read(routeObserverProvider);
      if (_routeObserver != observer) {
        _routeObserver?.unsubscribe(this);
        _routeObserver = observer;
      }
      observer.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    _refreshConfig();
  }

  @override
  void dispose() {
    _routeObserver?.unsubscribe(this);
    super.dispose();
  }

  /// Auth routes re-fetch `/config` whenever they become visible so changes
  /// to enabled sign-in methods are applied without restarting the app.
  void _refreshConfig() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.invalidate(appConfigProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final size = MediaQuery.sizeOf(context);
    final compact = size.height <= 740 || size.width <= 360;
    final locale = ref.watch(languageProvider);
    final topGap = compact ? 10.0 : (size.height * 0.04).clamp(12.0, 48.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: palette.isDark
            ? Brightness.light
            : Brightness.dark,
        statusBarBrightness: palette.isDark
            ? Brightness.dark
            : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: true,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const AuthBackdrop(),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    compact ? 13 : 19,
                    15,
                    compact ? 13 : 19,
                    26,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 41).clamp(0, 99999),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Header(
                          showBack: widget.showBack,
                          onBack: widget.onBack,
                          locale: locale,
                        ),
                        SizedBox(height: topGap),
                        _BrandBlock(compact: compact),
                        SizedBox(height: compact ? 14 : 24),
                        widget.child,
                        if (widget.legalNote) ...[
                          SizedBox(height: compact ? 13 : 20),
                          const _LegalNote(),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.showBack,
    required this.onBack,
    required this.locale,
  });

  final bool showBack;
  final VoidCallback? onBack;
  final String locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = languageNames[locale]!;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 42),
      child: Row(
        children: [
          if (showBack)
            GlassIconButton(
              icon: LucideIcons.arrowLeft,
              semanticLabel: context.tr('Back', 'နောက်သို့'),
              onTap: onBack ?? () => Navigator.of(context).maybePop(),
            )
          else
            const SizedBox(width: 42),
          const Spacer(),
          GlassPillButton(
            label: current,
            semanticLabel: context.tr('Switch language', 'ဘာသာစကားပြောင်းရန်'),
            onTap: () => chooseLanguage(context, ref),
          ),
        ],
      ),
    );
  }
}

class _BrandBlock extends StatelessWidget {
  const _BrandBlock({required this.compact});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      children: [
        Frost(
          radius: compact ? 17 : 25,
          blur: 18,
          rim: (palette.isDark ? palette.authBorder : const Color(0xffffffff))
              .toARGB32(),
          colors: palette.isDark
              ? const [Color(0xcc2a3f63), Color(0x80202f4c)]
              : const [Color(0xfbffffff), Color(0x75ffffff)],
          shadowColor: palette.isDark
              ? const Color(0x55000000)
              : const Color(0x2b134fa6),
          shadowBlur: 34,
          shadowOffset: const Offset(0, 16),
          child: SizedBox(
            width: compact ? 54 : 77,
            height: compact ? 54 : 77,
            child: Center(
              child: CustomPaint(
                size: compact ? const Size(33, 35) : const Size(45, 48),
                painter: BrandMark(dark: palette.isDark),
              ),
            ),
          ),
        ),
        SizedBox(height: compact ? 9 : 14),
        Text(
          'Sone See Yar',
          style: TextStyle(
            color: palette.ink,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.7,
            height: 1.25,
          ),
        ),
      ],
    );
  }
}

class _LegalNote extends StatelessWidget {
  const _LegalNote();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final my = Localizations.localeOf(context).languageCode == 'my';
    final linkStyle = TextStyle(
      color: palette.authAccent,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      height: 1.5,
    );
    final textStyle = TextStyle(
      color: palette.authHint,
      fontSize: 13,
      height: 1.5,
    );
    Widget link(String label, String route) => Semantics(
      link: true,
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap(() => context.push(route)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          child: Text(label, style: linkStyle),
        ),
      ),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 330),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Icon(LucideIcons.info, size: 15, color: palette.authHint),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: Localizations.localeOf(context).languageCode == 'zh'
                    ? [
                        Text('继续即表示您同意', style: textStyle),
                        link('使用条款', '/pages/terms'),
                        Text('和', style: textStyle),
                        link('隐私政策', '/pages/privacy'),
                      ]
                    : my
                    ? [
                        Text('ဆက်လက်အသုံးပြုခြင်းဖြင့် ', style: textStyle),
                        link('စည်းကမ်းချက်များ', '/pages/terms'),
                        Text(' နှင့် ', style: textStyle),
                        link('ကိုယ်ရေးမူဝါဒ', '/pages/privacy'),
                        Text(' ကို လက်ခံပါသည်။', style: textStyle),
                      ]
                    : [
                        Text(
                          'By continuing, you agree to our ',
                          style: textStyle,
                        ),
                        link('Terms', '/pages/terms'),
                        Text(' and ', style: textStyle),
                        link('Privacy Policy', '/pages/privacy'),
                        Text('.', style: textStyle),
                      ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
