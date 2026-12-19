import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_push_messaging_service.dart';
import 'noop_push_messaging_service.dart';
import 'push_messaging_service.dart';
import 'url_launcher_service.dart';

/// True only after Firebase initialized successfully on a supported platform.
/// Tests and unsupported platforms keep the no-op implementation.
final firebaseReadyProvider = Provider<bool>((ref) => false);

final pushMessagingServiceProvider = Provider<PushMessagingService>((ref) {
  if (ref.watch(firebaseReadyProvider)) {
    return FirebasePushMessagingService();
  }
  return const NoopPushMessagingService();
});

final urlLauncherServiceProvider = Provider<UrlLauncherService>(
  (ref) => const UrlLauncherServiceImpl(),
);
