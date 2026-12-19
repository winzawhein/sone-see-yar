import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../../system/application/controllers/system_controller.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../../domain/services/notification_deep_link_resolver.dart';
import '../../data/repositories/notifications_repository_impl.dart';

export '../../../../core/push/push_providers.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepositoryImpl(ref.watch(remoteSourceProvider)),
);

final notificationDeepLinkResolverProvider =
    Provider<NotificationDeepLinkResolver>((ref) {
      return NotificationDeepLinkResolver(
        billingEnabled: ref.watch(billingEnabledProvider),
        chatEnabled: ref.watch(chatEnabledProvider),
      );
    });
