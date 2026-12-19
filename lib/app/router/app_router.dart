import '../../features/marketplace/domain/marketplace.dart';
import '../../features/marketplace/presentation/widgets/listing_card.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/route_location.dart';
import '../../core/services/session.dart';
import '../../features/auth/application/services/auth_deep_link_guard.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/chat/presentation/pages/chat_page.dart';
import '../../features/chat/presentation/pages/thread_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/devices/presentation/pages/devices_page.dart';
import '../../features/favorites/presentation/pages/favorites_page.dart';
import '../../features/listings/presentation/pages/listings_page.dart';
import '../../features/marketplace/presentation/pages/marketplace_page.dart';
import '../../features/my_listings/presentation/pages/publish_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/orders/presentation/pages/orders_page.dart';
import '../../features/pages/presentation/pages/static_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/shop/presentation/pages/shop_page.dart';
import '../../l10n/strings.dart';
import '../menu_page.dart';
import 'destinations.dart';
import 'placeholder_page.dart';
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
          GoRoute(path: 'results', builder: (_, _) => const ResultsPage()),
          GoRoute(path: 'search', redirect: (_, _) => Routes.root),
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
            builder: (_, state) => ThreadPage(id: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'messages',
            redirect: (_, state) => _withQuery('/chat', state.uri),
          ),
          GoRoute(
            path: 'messages/:id',
            redirect: (_, state) =>
                '/chat/${Uri.encodeComponent(state.pathParameters['id']!)}',
          ),
          GoRoute(
            path: 'profile',
            builder: (context, _) =>
                ProfilePage(title: context.tr('Profile', 'ကိုယ်ရေးအချက်အလက်')),
          ),
          GoRoute(
            path: 'profile/settings',
            builder: (context, _) => RoutePlaceholderPage(
              title: context.tr('Profile settings', 'ကိုယ်ရေး ဆက်တင်များ'),
              tab: 4,
            ),
          ),
          GoRoute(
            path: 'profile/shop',
            builder: (context, _) => ShopPage(
              title: context.tr('Shop settings', 'ဆိုင် ဆက်တင်များ'),
            ),
          ),
          GoRoute(
            path: 'profile/orders',
            builder: (context, _) =>
                OrdersPage(title: context.tr('Orders', 'အော်ဒါများ')),
          ),
          GoRoute(
            path: 'profile/orders/:id',
            builder: (context, _) => OrdersPage(
              title: context.tr('Order details', 'အော်ဒါအသေးစိတ်'),
            ),
          ),
          GoRoute(
            path: 'profile/dashboard',
            builder: (context, _) =>
                DashboardPage(title: context.tr('Dashboard', 'အနှစ်ချုပ်')),
          ),
          GoRoute(
            path: 'profile/devices',
            builder: (context, _) =>
                DevicesPage(title: context.tr('Devices', 'စက်များ')),
          ),
          GoRoute(
            path: 'profile/listings/:id/edit',
            builder: (context, _) => RoutePlaceholderPage(
              title: context.tr('Edit listing', 'ကြော်ငြာပြင်ရန်'),
            ),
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
            builder: (context, _) => NotificationsPage(
              title: context.tr('Alerts', 'အသိပေးချက်များ'),
            ),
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
            builder: (context, _) => RoutePlaceholderPage(
              title: context.tr('Listing details', 'ကြော်ငြာအသေးစိတ်'),
            ),
          ),
          GoRoute(
            path: 'shops/:slug',
            builder: (context, _) =>
                RoutePlaceholderPage(title: context.tr('Shop', 'ဆိုင်')),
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
