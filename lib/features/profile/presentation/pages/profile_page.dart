import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/config/environment.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../core/services/route_observer.dart';
import '../../../../core/services/session.dart';
import '../../../../core/services/taps.dart';
import '../../../../core/storage/snapshots.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/providers/theme.dart';
import '../../../../shared/widgets/action_bar.dart';
import '../../../../shared/widgets/frost.dart' as palette;
import '../../../../shared/widgets/glass/glass_backdrop.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_list_row.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_sheet.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../../shared/widgets/glass/glass_toast.dart';
import '../../../favorites/application/controllers/favorites_controller.dart';
import '../../../my_listings/application/controllers/my_listings_controller.dart';
import '../../../my_listings/application/providers/my_listings_providers.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../application/controllers/profile_controller.dart';
import '../utils/profile_copy.dart';
import '../widgets/profile_account_card.dart';
import '../widgets/profile_listings_section.dart';
import '../widgets/profile_quick_links.dart';
import '../widgets/profile_shell.dart';
import '../widgets/static_info_panel.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key, required this.title});
  final String title;

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> with RouteAware {
  RouteObserver<PageRoute<dynamic>>? _routeObserver;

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
    if (!mounted || ref.read(sessionTokenProvider) == null) return;
    ref.read(profileOverviewProvider.notifier).refresh();
  }

  @override
  void dispose() {
    _routeObserver?.unsubscribe(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final token = ref.watch(sessionTokenProvider);
    final router = GoRouter.maybeOf(context);
    final queryTab =
        router?.routerDelegate.currentConfiguration.uri.queryParameters['tab'];
    final requestedTab = queryTab == null ? null : parseMyListingTab(queryTab);
    if (requestedTab != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final current = GoRouter.maybeOf(context)
            ?.routerDelegate
            .currentConfiguration
            .uri
            .queryParameters['tab'];
        ref.read(myListingTabProvider.notifier).syncFromQuery(current);
      });
    }
    final storedTab = ref.watch(myListingTabProvider);
    final MyListingTab tab = requestedTab ?? storedTab;

    return Scaffold(
      extendBody: true,
      backgroundColor: palette.bg,
      bottomNavigationBar: const ActionBar(index: 4),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const GlassBackdropBlobs(),
          SafeArea(
            bottom: false,
            child: ProfileContentWidth(
              child: Column(
                children: [
                  _ProfileHeader(
                    title: widget.title,
                    guest: token == null,
                    onSettings: () {
                      if (token == null) {
                        showModalBottomSheet<void>(
                          context: context,
                          showDragHandle: true,
                          isScrollControlled: true,
                          useSafeArea: true,
                          builder: (sheet) => SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: SafeArea(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    sheet.tr('Settings', 'ဆက်တင်များ'),
                                    style: Theme.of(sheet).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 14),
                                  const StaticInfoPanel(),
                                  const SizedBox(height: 14),
                                  GlassSecondaryButton(
                                    label: sheet.tr('Log in', 'ဝင်ရန်'),
                                    onPressed: () {
                                      Navigator.pop(sheet);
                                      _requireLogin(
                                        context,
                                        '/profile/settings',
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      } else {
                        context.push('/profile/settings');
                      }
                    },
                  ),
                  Expanded(
                    child: token == null
                        ? _GuestProfile(
                            onRequireLogin: (target) =>
                                _requireLogin(context, target),
                          )
                        : _AuthenticatedProfile(tab: tab),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void _requireLogin(BuildContext context, String target) {
  final location = Uri(
    path: '/login',
    queryParameters: {'next': target},
  ).toString();
  context.push(location);
}

class _ProfileHeader extends ConsumerWidget {
  const _ProfileHeader({
    required this.title,
    required this.guest,
    required this.onSettings,
  });
  final String title;
  final bool guest;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final dark = ref.watch(isDarkModeProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 16, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: palette.ink,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
          ),
          GlassIconButton(
            icon: dark ? LucideIcons.sun : LucideIcons.moon,
            semanticLabel: dark
                ? context.tr('Light mode', 'နေ့အလင်းစနစ်')
                : context.tr('Dark mode', 'ညဘက်သုံးစနစ်'),
            onTap: () => ref.read(themeModeProvider.notifier).toggle(),
          ),
          const SizedBox(width: 8),
          GlassIconButton(
            icon: LucideIcons.settings,
            semanticLabel: context.tr('Settings', 'ဆက်တင်များ'),
            onTap: onSettings,
          ),
          if (!guest) ...[
            const SizedBox(width: 8),
            GlassIconButton(
              icon: LucideIcons.logOut,
              semanticLabel: context.tr('Log out', 'ထွက်ရန်', '退出登录'),
              enabled: !ref.watch(
                profileControllerProvider.select(
                  (state) => state.isPending('logout'),
                ),
              ),
              onTap: () =>
                  ref.read(profileControllerProvider.notifier).logout(),
            ),
          ],
        ],
      ),
    );
  }
}

class _GuestProfile extends ConsumerWidget {
  const _GuestProfile({required this.onRequireLogin});
  final void Function(String target) onRequireLogin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final billing = ref.watch(billingEnabledProvider);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 128),
      children: [
        GlassPanel(
          radius: 24,
          blur: 24,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.isDark
                          ? const Color(0x1f92caff)
                          : const Color(0x14245aca),
                      border: Border.all(color: palette.rim),
                    ),
                    child: Icon(
                      LucideIcons.userRound,
                      size: 25,
                      color: palette.brand,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr(
                            'Sign in to your account',
                            'သင့်အကောင့်သို့ ဝင်ရောက်ပါ',
                          ),
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.tr(
                            'Manage your listings, saved items and settings.',
                            'ကြော်ငြာများ၊ သိမ်းထားများနှင့် ဆက်တင်များကို စီမံပါ။',
                          ),
                          style: TextStyle(
                            color: palette.muted,
                            fontSize: 12.5,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GlassPrimaryButton(
                label: context.tr('Sign in', 'အကောင့်ဝင်ရန်'),
                onPressed: tap(() => context.go('/login?next=%2Fprofile')),
              ),
              const SizedBox(height: 10),
              GlassSecondaryButton(
                label: context.tr('Create account', 'အကောင့်ဖန်တီးရန်'),
                onPressed: tap(() => context.go('/register?next=%2Fprofile')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassPanel(
          radius: 22,
          blur: 20,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              GlassListRow(
                title: context.tr('Saved', 'သိမ်းထားသည်များ'),
                leading: GlassIconTile(icon: LucideIcons.heart),
                showDivider: true,
                onTap: () => context.push('/favorites'),
              ),
              GlassListRow(
                title: context.tr('My listings', 'ကျွန်ုပ်၏ ကြော်ငြာများ'),
                leading: GlassIconTile(icon: LucideIcons.layers),
                onTap: () => onRequireLogin('/profile?tab=public'),
              ),
            ],
          ),
        ),
        if (billing) ...[
          const SizedBox(height: 14),
          ProfileQuickLinks(guest: true, requireLogin: onRequireLogin),
        ],
      ],
    );
  }
}

class _AuthenticatedProfile extends ConsumerStatefulWidget {
  const _AuthenticatedProfile({required this.tab});
  final MyListingTab tab;

  @override
  ConsumerState<_AuthenticatedProfile> createState() =>
      _AuthenticatedProfileState();
}

class _AuthenticatedProfileState extends ConsumerState<_AuthenticatedProfile> {
  Future<void> _chooseProfilePhoto() async {
    if (ref.read(profileControllerProvider).isPending('avatar')) return;
    final source = await showGlassBottomSheet<ImageSource>(
      context: context,
      title: context.tr('Choose photo', 'ဓာတ်ပုံ ရွေးပါ'),
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GlassListRow(
            title: context.tr('Camera', 'ကင်မရာ'),
            leading: const GlassIconTile(icon: LucideIcons.camera),
            showDivider: true,
            onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
          ),
          GlassListRow(
            title: context.tr('Gallery', 'ပြခန်း'),
            leading: const GlassIconTile(icon: LucideIcons.image),
            onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
          ),
        ],
      ),
    );
    if (source == null || !mounted) return;
    try {
      final picked = await ref
          .read(imagePickerServiceProvider)
          .pickImage(
            source: source,
            maxWidth: 1200,
            maxHeight: 1200,
            imageQuality: 85,
          );
      if (picked == null || !mounted) return;
      await ref.read(profileControllerProvider.notifier).uploadAvatar(picked);
    } on ImagePickException catch (error) {
      if (!mounted) return;
      showGlassToast(
        context,
        profileErrorText(context, error.code),
        tone: GlassBannerTone.error,
      );
    } catch (_) {
      if (!mounted) return;
      showGlassToast(
        context,
        profileErrorText(context, 'picker_failed'),
        tone: GlassBannerTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(profileOverviewProvider);
    final online = ref.watch(onlineProvider).value;
    final billing = ref.watch(billingEnabledProvider);

    ref.listen<ProfileActionState>(profileControllerProvider, (previous, next) {
      if (!mounted) return;
      final failure = next.failure;
      if (failure != null && failure != previous?.failure) {
        showGlassToast(
          context,
          profileFailureMessage(context, failure),
          tone: GlassBannerTone.error,
        );
        return;
      }
      final message = next.message;
      if (message != null &&
          message != previous?.message &&
          next.failure == null) {
        showGlassToast(context, message, tone: GlassBannerTone.success);
      }
    });

    return overview.when(
      loading: () => ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 128),
        children: const [GlassLoading(cards: 4, cardHeight: 120)],
      ),
      error: (error, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 128),
        children: [
          GlassErrorState(
            error: error,
            message: context.tr(
              'Could not load your profile. Check your connection and try again.',
              'သင့်ပရိုဖိုင်ကို မရယူနိုင်ပါ။ အင်တာနက်စစ်ပြီး ထပ်စမ်းပါ။',
            ),
            onRetry: () => ref.read(profileOverviewProvider.notifier).refresh(),
          ),
        ],
      ),
      data: (data) {
        final user = data.user;
        return RefreshIndicator(
          onRefresh: () async {
            if (!mounted) return;
            await ref.read(profileOverviewProvider.notifier).refresh();
            if (!mounted) return;
            ref.invalidate(myListingsCountsProvider);
            if (widget.tab == MyListingTab.favorites) {
              await ref.read(favoritesControllerProvider.notifier).refresh();
            } else {
              await ref.read(myListingsProvider(widget.tab).notifier).refresh();
            }
          },
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification.metrics.pixels >=
                  notification.metrics.maxScrollExtent - 320) {
                if (widget.tab == MyListingTab.favorites) {
                  ref.read(favoritesControllerProvider.notifier).loadMore();
                } else {
                  ref.read(myListingsProvider(widget.tab).notifier).loadMore();
                }
              }
              return false;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
              children: [
                if (online == false)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassBanner(
                      offline: true,
                      tone: GlassBannerTone.warning,
                      message: context.tr(
                        'You are offline. Some actions need a connection.',
                        'အင်တာနက်မရှိပါ။ အချို့လုပ်ဆောင်ချက်များအတွက် အင်တာနက်လိုအပ်သည်။',
                      ),
                    ),
                  ),
                ProfileAccountCard(
                  user: user,
                  shop: data.shop,
                  pointsBalance: data.pointsBalance ?? user.pointsBalance,
                  onAvatarTap: _chooseProfilePhoto,
                  avatarPreview: ref
                      .watch(profileControllerProvider)
                      .avatarPreview,
                  uploadingAvatar: ref
                      .watch(profileControllerProvider)
                      .isPending('avatar'),
                  onEdit: () => context.push('/profile/settings'),
                  onShopSettings: () => context.push('/profile/shop'),
                  onViewShop: () {
                    final slug = data.shop?.slug;
                    if (slug != null && slug.isNotEmpty) {
                      context.push('/shops/$slug');
                    }
                  },
                  onCreateShop: () => context.push('/profile/shop'),
                ),
                if (billing) ...[
                  const SizedBox(height: 14),
                  ProfileQuickLinks(),
                ],
                const SizedBox(height: 14),
                ProfileListingsSection(tab: widget.tab),
                const SizedBox(height: 18),
                Center(
                  child: Text(
                    'Sone See Yar · v${Environment.version}',
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
