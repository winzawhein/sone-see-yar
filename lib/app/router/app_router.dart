import '../../features/marketplace/domain/marketplace.dart';
import '../../features/marketplace/presentation/widgets/listing_card.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/route_location.dart';
import '../../core/services/route_observer.dart';
import '../../core/services/session.dart';
import '../../features/auth/application/services/auth_deep_link_guard.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/chat/presentation/pages/chat_page.dart';
import '../../features/chat/presentation/pages/thread_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/dashboard/presentation/pages/listing_stats_page.dart';
import '../../features/devices/presentation/pages/devices_page.dart';
import '../../features/favorites/presentation/pages/favorites_page.dart';
import '../../features/listings/presentation/pages/listings_page.dart';
import '../../features/marketplace/presentation/pages/marketplace_page.dart';
import '../../features/my_listings/presentation/pages/publish_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/orders/presentation/pages/order_detail_page.dart';
import '../../features/orders/presentation/pages/orders_page.dart';
import '../../features/pages/presentation/pages/static_page.dart';
import '../../features/profile/presentation/pages/change_password_page.dart';
import '../../features/profile/presentation/pages/change_phone_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/profile/presentation/pages/profile_settings_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/shop/presentation/pages/public_shop_page.dart';
import '../../features/shop/presentation/pages/shop_settings_page.dart';
import '../../l10n/strings.dart';
import '../menu_page.dart';
import 'destinations.dart';
import 'route_names.dart';

final initialLocationProvider = Provider<String>((ref) => Routes.root);

final routerProvider = Provider((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen<SessionState>(sessionProvider, (previous, next) {
    refresh.value++;
  });
  ref.listen(authRedirectProvider, (previous, next) {
    refresh.value++;
  });
  ref.listen<bool>(authTransitionHoldProvider, (previous, next) {
    refresh.value++;
  });
  final router = GoRouter(
    initialLocation: ref.read(initialLocationProvider),
    refreshListenable: refresh,
    observers: [ref.watch(routeObserverProvider)],
    redirect: (context, state) {
      final uri = state.uri;
      ref.read(routeLocationProvider).value = uri.toString();
      final session = ref.read(sessionProvider);
      final path = uri.path;
      final authRoute = isAuthPath(path);
      final authenticated = session.status == SessionStatus.authenticated;

      if (authenticated) {
        if (authRoute) {
          if (ref.read(authTransitionHoldProvider)) return null;
          final next = safeNext(uri.queryParameters['next']);
          return next ?? '/home';
        }
        return null;
      }

      // Session is restoring or guest. Bootstrap resolves restoring before
      // the router mounts; treating it as guest keeps guards deterministic.
      if (authRoute) return null;

      final redirect = ref.read(authRedirectProvider);
      if (redirect != null && redirect.forceLogin) {
        final next = safeNext(redirect.next);
        final query = <String, String>{
          'next': ?next,
          'reason': ?redirect.reason,
        };
        return Uri(
          path: Routes.login,
          queryParameters: query.isEmpty ? null : query,
        ).toString();
      }

      if (isPrivatePath(uri.toString())) {
        return Uri(
          path: Routes.login,
          queryParameters: {'next': uri.toString()},
        ).toString();
      }
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.root,
        builder: (_, _) => const MarketplacePage(),
        routes: [
          GoRoute(
            path: 'listing/:id',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id']!;
              final extra = state.extra;
              final transition =
                  extra is ListingTransition && extra.item.id == id
                  ? extra
                  : null;
              final Listing item = transition != null
                  ? transition.item
                  : (id: id, title: '', price: '', location: null, image: null);
              final reduced = MediaQuery.disableAnimationsOf(context);
              return CustomTransitionPage<void>(
                key: state.pageKey,
                transitionDuration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 380),
                reverseTransitionDuration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                transitionsBuilder: (_, animation, _, child) => FadeTransition(
                  opacity: animation.drive(
                    CurveTween(curve: Curves.easeOutCubic),
                  ),
                  child: child,
                ),
                child: ListingDetailPage(item, origin: transition?.origin),
              );
            },
          ),
          GoRoute(path: 'home', redirect: (_, _) => Routes.root),
          GoRoute(path: 'login', builder: (_, _) => const LoginPage()),
          GoRoute(path: 'register', builder: (_, _) => const RegisterPage()),
          GoRoute(
            path: 'forgot-password',
            builder: (_, _) => const ForgotPasswordPage(),
          ),
          GoRoute(
            path: 'results',
            builder: (_, _) => const SearchListingsPage(autofocus: false),
          ),
          GoRoute(
            path: 'search',
            builder: (_, state) {
              final slug = state.uri.queryParameters['category'];
              return SearchListingsPage(
                initialCategory: slug,
                autofocus: slug == null,
              );
            },
          ),
          GoRoute(path: 'menu', builder: (_, _) => const MenuPage()),
          GoRoute(path: 'publish', builder: (_, _) => const PublishPage()),
          GoRoute(
            path: 'sell',
            redirect: (_, state) => _withQuery('/publish', state.uri),
          ),
          GoRoute(
            path: 'chat',
            builder: (context, _) =>
                ChatPage(title: context.tr('Messages', 'စာများ')),
          ),
          GoRoute(
            path: 'chat/:id',
            builder: (_, state) => ThreadPage(
              id: state.pathParameters['id']!,
              listingId: state.uri.queryParameters['listing_id'],
              direct: state.uri.queryParameters['direct'] == '1',
            ),
          ),
          GoRoute(
            path: 'messages',
            redirect: (_, state) => _withQuery('/chat', state.uri),
          ),
          GoRoute(
            path: 'messages/:id',
            redirect: (_, state) => _withQuery(
              '/chat/${Uri.encodeComponent(state.pathParameters['id']!)}',
              state.uri,
            ),
          ),
          GoRoute(
            path: 'profile',
            builder: (context, _) =>
                ProfilePage(title: context.tr('Profile', 'ကိုယ်ရေး')),
            routes: [
              GoRoute(
                path: 'settings',
                builder: (_, _) => const ProfileSettingsPage(),
                routes: [
                  GoRoute(
                    path: 'phone',
                    builder: (_, _) => const ChangePhonePage(),
                  ),
                  GoRoute(
                    path: 'password',
                    builder: (_, _) => const ChangePasswordPage(),
                  ),
                ],
              ),
              GoRoute(
                path: 'shop',
                builder: (_, state) => ShopSettingsPage(
                  upgrade: state.uri.queryParameters['upgrade'] == '1',
                ),
              ),
              GoRoute(
                path: 'orders',
                builder: (_, _) => const OrdersPage(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, state) =>
                        OrderDetailPage(id: state.pathParameters['id']!),
                  ),
                ],
              ),
              GoRoute(
                path: 'dashboard',
                builder: (_, _) => const DashboardPage(),
                routes: [
                  GoRoute(
                    path: 'listings/:id',
                    builder: (_, state) =>
                        ListingStatsPage(id: state.pathParameters['id']!),
                  ),
                ],
              ),
              GoRoute(path: 'devices', builder: (_, _) => const DevicesPage()),
              GoRoute(
                path: 'listings/:id/edit',
                builder: (_, state) =>
                    PublishPage(editListingId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: 'favorites',
            builder: (context, _) => FavoritesPage(
              title: context.tr('Favorites', 'အကြိုက်ဆုံးများ'),
              tab: 4,
            ),
          ),
          GoRoute(
            path: 'alerts',
            builder: (context, _) =>
                NotificationsPage(title: context.tr('Alerts', 'အသိပေးချက်')),
          ),
          GoRoute(
            path: 'alerts/settings',
            builder: (context, _) => SettingsPage(
              title: context.tr('Alert settings', 'အသိပေးချက် ဆက်တင်များ'),
              tab: 3,
            ),
          ),
          GoRoute(
            path: 'notifications',
            redirect: (_, state) => _withQuery('/alerts', state.uri),
          ),
          GoRoute(
            path: 'settings',
            redirect: (_, state) => _withQuery('/alerts/settings', state.uri),
          ),
          GoRoute(
            path: 'my_listings',
            redirect: (_, _) => '/profile?tab=public',
          ),
          GoRoute(
            path: 'orders',
            redirect: (_, state) => _withQuery('/profile/orders', state.uri),
          ),
          GoRoute(
            path: 'devices',
            redirect: (_, state) => _withQuery('/profile/devices', state.uri),
          ),
          GoRoute(
            path: 'dashboard',
            redirect: (_, state) => _withQuery('/profile/dashboard', state.uri),
          ),
          GoRoute(
            path: 'shop',
            redirect: (_, state) => _withQuery('/profile/shop', state.uri),
          ),
          GoRoute(path: 'featured', redirect: (_, _) => '/profile'),
          GoRoute(
            path: 'listings',
            builder: (context, _) => ListingsPage(
              title: context.tr('Featured listings', 'အထူးကြော်ငြာများ'),
            ),
          ),
          GoRoute(
            path: 'listings/:id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              final extra = state.extra;
              final transition =
                  extra is ListingTransition && extra.item.id == id
                  ? extra
                  : null;
              final Listing item = transition != null
                  ? transition.item
                  : (id: id, title: '', price: '', location: null, image: null);
              return ListingDetailPage(item, origin: transition?.origin);
            },
          ),
          GoRoute(
            path: 'shops/:slug',
            builder: (_, state) =>
                PublicShopPage(slug: state.pathParameters['slug']!),
          ),
          GoRoute(
            path: 'pages/:slug',
            builder: (_, state) =>
                StaticPageScreen(slug: state.pathParameters['slug']!),
          ),
          for (final destination in destinations)
            if (!_handledDestinations.contains(destination.path))
              GoRoute(
                path: destination.path.substring(1),
                builder: (context, state) => destination.page(
                  destination.label(context),
                  state.pathParameters['id'],
                ),
              ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

String _withQuery(String path, Uri uri) =>
    uri.hasQuery ? '$path?${uri.query}' : path;

const _handledDestinations = {
  '/home',
  '/profile',
  '/favorites',
  '/my_listings',
  '/chat',
  '/notifications',
  '/orders',
  '/shop',
  '/devices',
  '/featured',
  '/dashboard',
  '/settings',
  '/listings',
};
