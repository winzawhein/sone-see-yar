import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/session.dart';
import '../../../dashboard/application/controllers/dashboard_controller.dart';
import '../../../devices/application/controllers/devices_controller.dart';
import '../../../favorites/application/controllers/favorites_controller.dart';
import '../../../featured/application/controllers/featured_controller.dart';
import '../../../marketplace/application/controllers/storefront.dart';
import '../../../my_listings/application/controllers/my_listings_controller.dart';
import '../../../notifications/application/controllers/notifications_controller.dart';
import '../../../orders/application/controllers/orders_controller.dart';
import '../../../profile/application/controllers/profile_controller.dart';
import '../../../settings/application/controllers/settings_controller.dart';
import '../../../shop/application/controllers/shop_controller.dart';
import '../../domain/entities/auth_session.dart';
import '../controllers/current_user_controller.dart';
import '../providers/auth_providers.dart';

void invalidateSessionData(Ref ref) {
  ref.invalidate(profileOverviewProvider);
  ref.invalidate(favoritesOverviewProvider);
  ref.invalidate(ordersOverviewProvider);
  ref.invalidate(dashboardOverviewProvider);
  ref.invalidate(shopOverviewProvider);
  ref.invalidate(devicesOverviewProvider);
  ref.invalidate(notificationsOverviewProvider);
  ref.invalidate(settingsOverviewProvider);
  ref.invalidate(myListingsOverviewProvider);
  ref.invalidate(featuredOverviewProvider);
  ref.invalidate(likesProvider);
}

class AuthSessionService {
  const AuthSessionService(this.ref);
  final Ref ref;

  Future<void> establish(AuthSession session) async {
    await ref
        .read(sessionProvider.notifier)
        .save(session.accessToken, user: session.user);
    ref.read(currentUserProvider.notifier).setFromAuth(session.user);
    invalidateSessionData(ref);
    unawaited(_syncPush());
  }

  Future<void> _syncPush() async {
    try {
      await ref.read(pushTokenSyncProvider).syncAfterAuth();
    } catch (_) {
      /* Best effort; never blocks auth. */
    }
  }

  Future<void> clearLocal({
    required String reason,
    String? next,
    String? message,
    bool forceLogin = true,
  }) async {
    await ref
        .read(sessionProvider.notifier)
        .expire(
          reason: reason,
          next: next,
          message: message,
          forceLogin: forceLogin,
          force: true,
        );
    ref.read(currentUserProvider.notifier).clear();
    ref.read(pushTokenSyncProvider).reset();
    invalidateSessionData(ref);
  }
}
