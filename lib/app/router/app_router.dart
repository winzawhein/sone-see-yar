import 'package:flutter/material.dart';

import '../../features/my_listings/presentation/pages/publish_page.dart';
import '../../features/chat/presentation/pages/thread_page.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/session.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/marketplace/presentation/pages/marketplace_page.dart';
import '../menu_page.dart';
import 'route_names.dart';
import 'destinations.dart';

final routerProvider = Provider((ref) {
  final signedIn = ValueNotifier(ref.read(sessionProvider) != null);
  ref.listen(sessionProvider, (prev, next) => signedIn.value = next != null);
  final router = GoRouter(
    refreshListenable: signedIn,
    redirect: (_, state) {
      final path = state.uri.path;
      if (path == Routes.login && signedIn.value) {
        final next = state.uri.queryParameters['next'];
        final target = Uri.tryParse(next ?? '');
        if (target == null ||
            target.hasScheme ||
            target.hasAuthority ||
            !target.path.startsWith('/')) {
          return Routes.menu;
        }
        if (target.path == '/publish' ||
            RegExp(r'^/chat/[a-zA-Z0-9_-]+$').hasMatch(target.path)) {
          return target.path;
        }
        return destinations.any(
              (d) =>
                  d.path == target.path ||
                  d.path.endsWith('/:id') &&
                      target.pathSegments.length == 2 &&
                      target.pathSegments.first == d.path.split('/')[1],
            )
            ? target.path
            : Routes.menu;
      }
      if (!signedIn.value &&
          (path == "/publish" ||
              destinations.any(
                (d) =>
                    d.private &&
                    d.path.split('/')[1] == path.split('/').elementAtOrNull(1),
              ))) {
        return Uri(
          path: Routes.login,
          queryParameters: {'next': path},
        ).toString();
      }
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.root,
        builder: (_, _) => const MarketplacePage(),
        routes: [
          GoRoute(path: 'results', builder: (_, _) => const ResultsPage()),
          GoRoute(path: 'publish', builder: (_, _) => const PublishPage()),
          GoRoute(
            path: 'chat/:id',
            builder: (_, s) => ThreadPage(id: s.pathParameters['id']!),
          ),
          GoRoute(path: 'menu', builder: (_, _) => const MenuPage()),
          GoRoute(path: 'login', builder: (_, _) => const LoginPage()),
          for (final d in destinations)
            GoRoute(
              path: d.path.substring(1),
              builder: (context, state) =>
                  d.page(d.label(context), state.pathParameters['id']),
            ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    signedIn.dispose();
  });
  return router;
});
